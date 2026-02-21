// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

library Types {
    struct Order {
        address maker;
        address nft;
        uint256 tokenId;
        address paymentToken;
        uint256 price;
        uint256 nonce;
        uint256 deadline;
        uint256 counter;
    }
}
