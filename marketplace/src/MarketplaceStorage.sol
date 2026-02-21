// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import {IConfig} from "./interfaces/IConfig.sol";
import {MarketplaceErrors} from "./interfaces/errors.sol";

abstract contract MarketplaceStorage {
    IConfig public config;

    mapping(address maker => mapping(uint256 nonce => bool)) public filledOrCanceledNonce;
    mapping(address maker => uint256) public counters;

    mapping(address => uint256) pendingNative;
    mapping(address => mapping(address => uint256)) pendingERC20;

    uint256[50] private __gap;
}
