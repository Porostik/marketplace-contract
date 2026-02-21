// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

interface MarketplaceErrors {
    error ListingAlreadyExist(address nft, uint256 tokenId, address maker);

    error WrongNftOwner(address nft, uint256 tokenId, address maker);

    error WrongPrice(address nft, uint256 tokenId, address maker, uint256 price);

    error NeedApproval(address nft, uint256 tokenId, address maker);

    error WrongMaker(address nft, uint256 tokenId, address sender);

    error WrongValue(address nft, uint256 tokenId, address buyer);

    error MarketplacePaused(address sender);

    error TokenNotAllowed(address nft, uint256 tokenId, address paymentToken);

    error WrongInitConfig(address config, address sender);

    error WrongNft(address nft, address sender);

    error WithdrawalFailed(address token, uint256 amount, address by);

    error NoTokensToWithdraw(address token, address by);

    error NonceAlreadyUsed(uint256 nonce, address sender);

    error OrderExpired(uint256 deadline, uint256 nonce, address buyer, address maker);

    error WrongSigner(address nft, uint256 tokenId, address sender);

    error WrongCounter(address nft, uint256 tokenId, uint256 currentCounter, address sender);

    error PermitError(address nft, uint256 tokenId, address sender);
}

interface ConfigErrors {
    error WrongInitialAdmin(address sender);

    error WrongAdmin(address sender);

    error WrongBps(uint256 newBps, address changedBy);

    error WrongFeeCollector(address feeCollector, address changedBy);

    error WrongAllowedToken(address wrongAddress);
}

interface FeeCollectorErrors {
    error WrongInitialTreasurer(address treasurer, address sender);

    error WrongTreasurer(address sender);

    error WithdrawalFailed(address to, uint256 amount);

    error WrongWithdrawalAddress(address to, address by);

    error InsufficientBalance(address to, address token, uint256 amount, uint256 balance, address by);
}
