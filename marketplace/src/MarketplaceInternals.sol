// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/interfaces/IERC2612.sol";
import "@openzeppelin/contracts/interfaces/IERC2981.sol";
import {MarketplaceStorage} from "./MarketplaceStorage.sol";
import {MarketplaceErrors} from "./interfaces/errors.sol";
import {MarketplaceEvents} from "./interfaces/events.sol";
import {OrderSignatureChecker} from "./OrderSignatureChecker.sol";
import {Types} from "./types/MarketplaceTypes.sol";

abstract contract MarketplaceInternals is MarketplaceStorage, OrderSignatureChecker {
    using SafeERC20 for IERC20;

    function _payByNative(Types.Order calldata order) internal {
        (uint256 royalty, uint256 fee, uint256 amount, address royaltyReceiver) = _getAmountWithFeeAndRoyalty(order);

        if(royalty > 0 && royaltyReceiver != address(0)) {
            (bool ok, ) = payable(royaltyReceiver).call{value: royalty}("");
            if(!ok) {
                _appendPendingNative(royaltyReceiver, royalty);
                emit MarketplaceEvents.RoyaltyDeferred(royaltyReceiver, order.paymentToken, royalty);
            }
        }

        _appendPendingNative(config.feeCollector(), fee);
        _appendPendingNative(order.maker, amount);
    }

    function _payByERC20(Types.Order calldata order) internal {
        (uint256 royalty, uint256 fee, uint256 amount, address royaltyReceiver) = _getAmountWithFeeAndRoyalty(order);

        IERC20 token = IERC20(order.paymentToken);

        token.safeTransferFrom(msg.sender, address(this), amount + fee + royalty);

        if(royalty > 0 && royaltyReceiver != address(0)) {
            _appendPendingERC20(royaltyReceiver, order.paymentToken, royalty);
            emit MarketplaceEvents.RoyaltyAccrued(royaltyReceiver, order.paymentToken, royalty);
        }

        _appendPendingERC20(config.feeCollector(), order.paymentToken, fee);
        _appendPendingERC20(order.maker, order.paymentToken, amount);
    }

    function _checkSig(Types.Order calldata order, bytes calldata sig) internal view {
        if(_checkOrderSignature(order, sig) != true) revert MarketplaceErrors.WrongSigner(order.nft, order.tokenId, msg.sender);
    }

    function _executeBuy(Types.Order calldata order, bytes calldata sig) internal {
        _checkOrderParams(order);
        _checkBuyValue(order);
        _checkNftOwnedAndApproved(order.nft, order.tokenId, order.maker);

        _checkSig(order, sig);

        filledOrCanceledNonce[order.maker][order.nonce] = true;

        if(order.paymentToken == address(0)) {
            _payByNative(order);
        } else {
            _payByERC20(order);
        }

        _sendNft(order);

        emit MarketplaceEvents.Soled(order.nft, order.tokenId, msg.sender, order.maker, order.price, order.paymentToken);
    }

    function _applyPermit(Types.Order calldata order, uint256 permitDeadline, uint8 v, bytes32 r, bytes32 s) internal {
        try IERC2612(order.paymentToken).permit(msg.sender, address(this), order.price, permitDeadline, v, r, s) {
        } catch {
            revert MarketplaceErrors.PermitError(order.nft, order.tokenId, msg.sender);
        }
    }

    function _withdraw(address token, bool revertIfZero) internal {
        uint256 amount;

        if(token == address(0)) {
            amount = _withdrawalNative(revertIfZero);
        } else {
            amount = _withdrawalERC20(token, revertIfZero);
        }

        if(amount > 0) {
            emit MarketplaceEvents.Withdraw(token, amount, msg.sender);
        }
    }

    function _withdrawalNative(bool revertIfZero) internal returns (uint256) {
        uint256 amount = pendingNative[msg.sender];
        if(amount == 0) {
            if(revertIfZero) {
                revert MarketplaceErrors.NoTokensToWithdraw(address(0), msg.sender);
            } else {
                return 0;
            }
        }
        pendingNative[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        if(!ok) revert MarketplaceErrors.WithdrawalFailed(address(0), amount, msg.sender);
        return amount;
    }

    function _withdrawalERC20(address token, bool revertIfZero) internal returns (uint256) {
        uint256 amount = pendingERC20[msg.sender][token];
        if(amount == 0) {
            if(revertIfZero) {
                revert MarketplaceErrors.NoTokensToWithdraw(token, msg.sender);
            } else {
                return 0;
            }
        }
        pendingERC20[msg.sender][token] = 0;
        IERC20(token).safeTransfer(msg.sender, amount);
        return amount;
    }

    function _getAmountWithFee(uint256 amount) internal view returns (uint256, uint256) {
        uint256 fee = (amount * config.feeBps()) / 10_000;

        return (amount - fee, fee);
    }

    function _getAmountWithFeeAndRoyalty(Types.Order calldata order) internal view returns (uint256, uint256, uint256, address) {
        (uint256 royalty, address royaltyReceiver, uint256 restAmount) = _calculateRoyalty(order);
        ( , uint256 fee) = _getAmountWithFee(restAmount);

        return (royalty, fee, restAmount, royaltyReceiver);
    }

    function _calculateRoyalty(Types.Order calldata order) internal view returns (uint256 royalty, address royaltyReceiver, uint256 restAmount) {
        if(!config.royaltiesEnabled()) return (0, address(0), order.price);
        try IERC2981(order.nft).royaltyInfo(order.tokenId, order.price) returns (address receiver, uint256 _amount) {
            if(receiver == address(0)) {
                return (0, address(0), order.price);
            }
            uint256 maxRoyalty = (order.price * config.royaltyMaxBps()) / 10_000;
            uint256 royaltyAmount = _amount < maxRoyalty ? _amount : maxRoyalty;
            return (royaltyAmount, receiver, order.price - royaltyAmount);
        } catch {
            return (0, address(0), order.price);
        }
    }

    function _appendPendingNative(address to, uint256 amount) internal {
        pendingNative[to] += amount;
    }

    function _appendPendingERC20(address to, address token, uint256 amount) internal {
        pendingERC20[to][token] += amount;
    }

    function _checkNftOwnedAndApproved(address nft, uint256 tokenId, address owner) internal view {
        IERC721 _nft = IERC721(nft);

        address nftOwner = _nft.ownerOf(tokenId);

        if(nftOwner != owner) revert MarketplaceErrors.WrongNftOwner(nft, tokenId, owner);
        
        address approval = _nft.getApproved(tokenId);

        if(approval != address(this) && !IERC721(nft).isApprovedForAll(owner, address(this))) revert MarketplaceErrors.NeedApproval(nft, tokenId, owner);
    }

    function _sendNft(Types.Order calldata order) internal {
        IERC721(order.nft).safeTransferFrom(order.maker, msg.sender, order.tokenId);
    }

    function _checkBuyValue(Types.Order calldata order) internal view {
        if(order.paymentToken == address(0) && msg.value != order.price) revert MarketplaceErrors.WrongValue(order.nft, order.tokenId, msg.sender);
        if(order.paymentToken != address(0) && msg.value != 0) revert MarketplaceErrors.WrongValue(order.nft, order.tokenId, msg.sender);
    }

    function _checkOrderParams(Types.Order calldata order) internal view {
        if(counters[order.maker] != order.counter) revert MarketplaceErrors.WrongCounter(order.nft, order.tokenId, counters[order.maker], msg.sender);
        if(order.price == 0) revert MarketplaceErrors.WrongPrice(order.nft, order.tokenId, order.maker, order.price);
        if(order.nft == address(0)) revert MarketplaceErrors.WrongNft(order.nft, msg.sender);
        if(order.maker == address(0)) revert MarketplaceErrors.WrongMaker(order.nft, order.tokenId, order.maker);
        if(order.paymentToken != address(0) && !config.isTokenAllowed(order.paymentToken)) revert MarketplaceErrors.TokenNotAllowed(order.nft, order.tokenId, order.paymentToken);
        if(filledOrCanceledNonce[order.maker][order.nonce]) revert MarketplaceErrors.NonceAlreadyUsed(order.nonce, msg.sender);
        if(block.timestamp > order.deadline) revert MarketplaceErrors.OrderExpired(order.deadline, order.nonce, msg.sender, order.maker);
    }
}
