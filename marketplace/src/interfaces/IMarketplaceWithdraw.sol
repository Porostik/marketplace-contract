// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

interface IMarketplaceWithdraw {
    function withdraw(address token) external;

    function batchWithdraw(address[] calldata tokens) external;
}
