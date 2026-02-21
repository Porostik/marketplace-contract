// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

interface IConfig {
    function isTokenAllowed(address token) external view returns (bool);

    function feeBps() external view returns (uint256);

    function feeCollector() external view returns (address);

    function paused() external view returns (bool);

    function royaltyMaxBps() external view returns (uint256); 

    function royaltiesEnabled() external view returns (bool);
}
