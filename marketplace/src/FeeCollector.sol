// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {FeeCollectorErrors} from "./interfaces/errors.sol";
import {FeeCollectorEvents} from "./interfaces/events.sol";
import {IMarketplaceWithdraw} from "./interfaces/IMarketplaceWithdraw.sol";

contract FeeCollector is ReentrancyGuard {
    using SafeERC20 for IERC20;

    address public treasurer;
    
    constructor(address _treasurer) {
        if(_treasurer == address(0)) revert FeeCollectorErrors.WrongInitialTreasurer(_treasurer, msg.sender);
        treasurer = _treasurer;
    }

    function withdraw(address to, address token, uint256 amount) public onlyTreasurer nonReentrant {
        if(to == address(0)) revert FeeCollectorErrors.WrongWithdrawalAddress(to, msg.sender);
        if(token == address(0)) {
            _withdrawNative(to, amount);
        } else {
            _withdrawERC20(to, token, amount);
        }
        emit FeeCollectorEvents.Withdrawal(to, token, amount, msg.sender);
    }

    function _withdrawNative(address to, uint256 amount) private {
        uint256 balance =  address(this).balance;
        if(balance < amount) revert FeeCollectorErrors.InsufficientBalance(to, address(0), amount, balance, msg.sender); 
        (bool ok, ) = payable(to).call{value: amount}("");
        if(!ok) revert FeeCollectorErrors.WithdrawalFailed(to, amount);
    }

    function _withdrawERC20(address to, address token, uint256 amount) private {
        IERC20 _token = IERC20(token);
        uint256 balance = _token.balanceOf(address(this));
        if(balance < amount) revert FeeCollectorErrors.InsufficientBalance(to, token, amount, balance, msg.sender);
        _token.safeTransfer(to, amount);
    }

    function changeTreasurer(address _treasurer) public onlyTreasurer {
        if(_treasurer == address(0)) revert FeeCollectorErrors.WrongInitialTreasurer(_treasurer, msg.sender);
        treasurer = _treasurer;
        emit FeeCollectorEvents.TreasurerChanged(_treasurer, msg.sender);
    }

    function claimFromMarketplace(address marketplace, address token) public onlyTreasurer {
        IMarketplaceWithdraw(marketplace).withdraw(token);
    }

    function claimBatchFromMarketplace(address marketplace, address[] calldata tokens) public onlyTreasurer {
        IMarketplaceWithdraw(marketplace).batchWithdraw(tokens);
    }

    modifier onlyTreasurer() {
        if(msg.sender != treasurer) revert FeeCollectorErrors.WrongTreasurer(msg.sender);
        _;
    }

    receive() external payable {}
}
