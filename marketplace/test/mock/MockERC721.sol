// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

contract MockERC721 is ERC721("TNFT", "T") {
    function mint(address to, uint256 tokenId) external { _mint(to, tokenId); }
}
