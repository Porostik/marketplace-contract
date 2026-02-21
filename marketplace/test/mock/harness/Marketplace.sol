// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import {Marketplace} from "../../../src/Marketplace.sol";
import {Types} from "../../../src/types/MarketplaceTypes.sol";
import {IConfig} from "../../../src/interfaces/IConfig.sol";

contract MarketplaceHarness is Marketplace {
    constructor(IConfig _config) Marketplace() { }
    
    function getOrderDigest(Types.Order calldata order) public view returns (bytes32) {
        return _hashOrder(order);
    } 
}
