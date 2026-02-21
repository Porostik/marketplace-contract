// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/interfaces/IERC1271.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin-contracts-upgradeable/contracts/utils/cryptography/EIP712Upgradeable.sol";
import {Types} from "./types/MarketplaceTypes.sol";

abstract contract OrderSignatureChecker is EIP712Upgradeable {
    bytes4 private constant ERC1271_MAGIC_VALUE = 0x1626ba7e;

    bytes32 private constant TYPED_HASH = 
        keccak256("Order(address maker, address nft, uint256 tokenId, address paymentToken, uint256 price, uint256 nonce, uint256 deadline, uint256 counter)");

    function __OrderSignatureChecker_init() internal onlyInitializing {
        __EIP712_init("Marketplace", "1");
    }

    function _checkOrderSignature(Types.Order calldata order, bytes calldata signature) internal view returns (bool) {
        bytes32 digest = _hashOrder(order);

        if(order.maker.code.length == 0) {
            return ECDSA.recover(digest, signature) == order.maker;
        } else {
            try IERC1271(order.maker).isValidSignature(digest, signature) returns (bytes4 magicValue) {
                if(magicValue == ERC1271_MAGIC_VALUE) return true;
                return false;
            } catch {
                return false;
            }
        }
    }

    function _hashOrder(Types.Order calldata order) internal view returns (bytes32) {
        bytes32 hashedOrder = keccak256(abi.encode(
            TYPED_HASH,
            order.maker,
            order.nft,
            order.tokenId,
            order.paymentToken,
            order.price,
            order.nonce,
            order.deadline,
            order.counter
        ));

        return _hashTypedDataV4(hashedOrder);
    }
}
