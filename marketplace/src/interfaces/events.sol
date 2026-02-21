// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

interface MarketplaceEvents {
    event Soled(address indexed nft, uint256 tokenId, address indexed buyer, address indexed maker, uint256 price, address paymentToken);

    event Withdraw(address token, uint256 amount, address by);

    event OrderCanceled(uint256 nonce, address by);

    event AllOrdersCanceled(address by);

    event RoyaltyDeferred(address indexed receiver, address indexed token , uint256 amount);

    event RoyaltyAccrued(address indexed receiver, address indexed token , uint256 amount);
}

interface ConfigEvents {
    event FeeBpsChanged(uint256 oldFeeBps, uint256 newFeeBps, address changedBy);

    event RoyaltiesMaxBpsChanged(uint256 oldFeeBps, uint256 newFeeBps, address changedBy);

    event PauseChanged(address sender, bool isPaused);

    event TokenAllowedChanged(address token, bool allowed, address changeBy);
}

interface FeeCollectorEvents {
    event Withdrawal(address to, address token, uint256 amount, address by);

    event TreasurerChanged(address newTreasurer, address by);
}
