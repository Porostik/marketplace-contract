// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import {ConfigErrors} from "./interfaces/errors.sol";
import {ConfigEvents} from "./interfaces/events.sol";
import {IConfig} from "./interfaces/IConfig.sol";

contract Config is IConfig {
    address public admin;
    uint256 public feeBps;
    address public feeCollector;
    uint256 public royaltyMaxBps;
    bool public paused = false;
    bool public royaltiesEnabled = true;

    mapping(address token => bool) public allowedTokens;

    constructor(address _feeCollector, address _admin, uint256 _feeBps, uint256 _royaltyMaxBps) {
        if(_admin == address(0)) revert ConfigErrors.WrongInitialAdmin(msg.sender);
        if(_feeCollector == address(0)) revert ConfigErrors.WrongFeeCollector(_feeCollector, msg.sender);
        _checkBps(_feeBps);
        _checkBps(_royaltyMaxBps);

        admin = _admin;
        feeCollector = _feeCollector;
        feeBps = _feeBps;
        royaltyMaxBps = _royaltyMaxBps;
    }

    function setFeeBps(uint256 _feeBps) public onlyAdmin {
        _checkBps(_feeBps);

        uint256 oldFeeBps = feeBps;

        feeBps = _feeBps;

        emit ConfigEvents.FeeBpsChanged(oldFeeBps, _feeBps, msg.sender);
    }

    function setRoyaltyMaxBps(uint256 _royaltyMaxBps) public onlyAdmin {
        _checkBps(_royaltyMaxBps);

        uint256 oldFeeBps = royaltyMaxBps;

        royaltyMaxBps = _royaltyMaxBps;

        emit ConfigEvents.RoyaltiesMaxBpsChanged(oldFeeBps, _royaltyMaxBps, msg.sender);
    }

    function changePaused(bool isPaused) public onlyAdmin {
        paused = isPaused;
        emit ConfigEvents.PauseChanged(msg.sender, isPaused);
    }

    function setTokensAllowed(address[] calldata tokens, bool isAllowed) public onlyAdmin {
        for(uint i = 0; i < tokens.length; i++) {
            address token = tokens[i];
            if(token == address(0) || token == address(this)) revert ConfigErrors.WrongAllowedToken(token);
            allowedTokens[token] = isAllowed;
            emit ConfigEvents.TokenAllowedChanged(token, isAllowed, msg.sender);
        }
    }

    function isTokenAllowed(address token) public view returns (bool) {
        return allowedTokens[token];
    }

    function _checkBps(uint256 _feeBps) private view {
        if(_feeBps > 10_000) revert ConfigErrors.WrongBps(_feeBps, msg.sender);
    }

    modifier onlyAdmin() {
        if(admin != msg.sender) revert ConfigErrors.WrongAdmin(msg.sender);
        _;
    }
}
