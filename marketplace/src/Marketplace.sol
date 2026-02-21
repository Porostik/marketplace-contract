// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC2612} from "@openzeppelin/contracts/interfaces/IERC2612.sol";
import {Initializable} from "@openzeppelin-contracts-upgradeable/contracts/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin-contracts-upgradeable/contracts/proxy/utils/UUPSUpgradeable.sol";
import {OwnableUpgradeable} from "@openzeppelin-contracts-upgradeable/contracts/access/OwnableUpgradeable.sol";
import {MarketplaceErrors} from "./interfaces/errors.sol";
import {MarketplaceEvents} from "./interfaces/events.sol";
import {IConfig} from "./interfaces/IConfig.sol";
import {IMarketplaceWithdraw} from "./interfaces/IMarketplaceWithdraw.sol";
import {MarketplaceInternals} from "./MarketplaceInternals.sol";
import {Types} from "./types/MarketplaceTypes.sol";

contract Marketplace is IMarketplaceWithdraw, Initializable, UUPSUpgradeable, OwnableUpgradeable, ReentrancyGuard, MarketplaceInternals {
    constructor() { _disableInitializers(); }
    
    function initialize(IConfig _config) public initializer {
        __Ownable_init(msg.sender);
        __OrderSignatureChecker_init();

        if(address(_config) == address(0)) revert MarketplaceErrors.WrongInitConfig(address(_config), msg.sender);
        config = _config;
    }

    function cancelOrder(uint256 nonce) public checkPaused {
        if(filledOrCanceledNonce[msg.sender][nonce]) revert MarketplaceErrors.NonceAlreadyUsed(nonce, msg.sender);
        filledOrCanceledNonce[msg.sender][nonce] = true;
        emit MarketplaceEvents.OrderCanceled(nonce, msg.sender);
    }

    function cancelAllOrders() public checkPaused {
        counters[msg.sender] += 1;
        emit MarketplaceEvents.AllOrdersCanceled(msg.sender);
    }

    function buy(Types.Order calldata order, bytes calldata sig) public payable checkPaused nonReentrant {
        _executeBuy(order, sig);
    }

    function buyWithPermit(Types.Order calldata order, bytes calldata sig, uint256 permitDeadline, uint8 v, bytes32 r, bytes32 s) public nonReentrant checkPaused {
        _applyPermit(order, permitDeadline, v, r, s);
        _executeBuy(order, sig);
    }

    function withdraw(address token) public nonReentrant {
        _withdraw(token, true);
    }

    function batchWithdraw(address[] calldata tokens) public nonReentrant {
        for(uint i = 0; i < tokens.length; i++) {
            _withdraw(tokens[i], false);
        }
    }

    function getPendingNative(address by) public view returns (uint256) {
        return pendingNative[by];
    }

    function getPendingERC20(address by, address token) public view returns (uint256) {
        return pendingERC20[by][token];
    }

    function hashOrder(Types.Order calldata order) public view returns (bytes32) {
        return _hashOrder(order);
    }

    function isNonceUsed(address maker, uint256 nonce) public view returns (bool) {
        return filledOrCanceledNonce[maker][nonce];
    }

    function counterOf(address maker) public view returns (uint256) {
        return counters[maker];
    }

    function quote(Types.Order calldata order) public view returns (uint256, uint256, uint256) {
        (uint256 feeAmount, uint256 royaltyAmount, uint256 makerAmount, ) = _getAmountWithFeeAndRoyalty(order);

        return (makerAmount, feeAmount, royaltyAmount);
    }

    modifier checkPaused() {
        if(config.paused()) revert MarketplaceErrors.MarketplacePaused(msg.sender);
        _;
    }

    function _authorizeUpgrade(address newImplementation)
        internal
        override
        onlyOwner
    {}
}
