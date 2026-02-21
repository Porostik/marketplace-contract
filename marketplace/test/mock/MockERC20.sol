// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockERC20 is ERC20("TEST", "TST") {
    function mint(address to, uint256 amount) external { _mint(to, amount); }
}
