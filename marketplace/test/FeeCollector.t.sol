// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {FeeCollectorEvents} from "../src/interfaces/events.sol";
import {FeeCollectorErrors} from "../src/interfaces/errors.sol";
import {FeeCollector} from "../src/FeeCollector.sol";
import {MockERC20} from "./mock/MockERC20.sol";

contract FeeCollectorTest is Test {
    address public treasurer;
    MockERC20 erc20Token;
    FeeCollector feeCollector;

    function setUp() public {
        treasurer = makeAddr("treasurer");
        feeCollector = new FeeCollector(treasurer);
        erc20Token = new MockERC20();

        vm.deal(address(feeCollector), 1 ether);
        erc20Token.mint(address(feeCollector), 1_000);
    }

    function test_withdraw_native() public {
        uint256 oldBalance = treasurer.balance;
        vm.expectEmit(true, true, true, true, address(feeCollector));
        emit FeeCollectorEvents.Withdrawal(treasurer, address(0), 1 ether, treasurer);
        vm.prank(treasurer);
        feeCollector.withdraw(treasurer, address(0), 1 ether);
        assertEq(treasurer.balance, oldBalance + 1 ether);
        assertEq(address(feeCollector).balance, 0);
    }

    function test_withdraw_erc20() public {
        uint256 oldBalance = erc20Token.balanceOf(treasurer);
        vm.expectEmit(true, true, true, true, address(feeCollector));
        emit FeeCollectorEvents.Withdrawal(treasurer, address(erc20Token), 1_000, treasurer);
        vm.prank(treasurer);
        feeCollector.withdraw(treasurer, address(erc20Token), 1_000);
        assertEq(erc20Token.balanceOf(treasurer), oldBalance + 1_000);
        assertEq(erc20Token.balanceOf(address(feeCollector)), 0);
    }

    function test_revert_with_wrong_withdraw_address() public {
        vm.expectRevert(abi.encodeWithSelector(FeeCollectorErrors.WrongWithdrawalAddress.selector, address(0), treasurer));
        vm.prank(treasurer);
        feeCollector.withdraw(address(0), address(erc20Token), 1_000);
    }

    function test_change_treasurer() public {
        address newTreasurer = makeAddr("newTreasurer");
        vm.expectEmit(true, true, true, true, address(feeCollector));
        emit FeeCollectorEvents.TreasurerChanged(newTreasurer, treasurer);
        vm.prank(treasurer);
        feeCollector.changeTreasurer(newTreasurer);
        assertEq(feeCollector.treasurer(), newTreasurer);
    }

    function test_revert_with_wrong_treasurer() public {
        address wrongTreasurer = makeAddr("wrongTreasurer");

        vm.expectRevert(abi.encodeWithSelector(FeeCollectorErrors.WrongTreasurer.selector, wrongTreasurer));
        vm.prank(wrongTreasurer);
        feeCollector.changeTreasurer(wrongTreasurer);

        vm.expectRevert(abi.encodeWithSelector(FeeCollectorErrors.WrongTreasurer.selector, wrongTreasurer));
        vm.prank(wrongTreasurer);
        feeCollector.withdraw(wrongTreasurer, address(erc20Token), 1_000);
    }

    function test_revert_when_insufficient_balance_native() public {
        uint256 oldTreasurerBalance = treasurer.balance;
        uint256 oldFeeCollectorBalance = address(feeCollector).balance;

        vm.expectRevert(abi.encodeWithSelector(FeeCollectorErrors.InsufficientBalance.selector, treasurer, address(0), 2 ether, oldFeeCollectorBalance, treasurer));
        vm.prank(treasurer);
        feeCollector.withdraw(treasurer, address(0), 2 ether);
        assertEq(treasurer.balance, oldTreasurerBalance);
        assertEq(address(feeCollector).balance, oldFeeCollectorBalance);
    }

    function test_revert_when_insufficient_balance_erc20() public {
        uint256 oldTreasurerBalance = erc20Token.balanceOf(treasurer);
        uint256 oldFeeCollectorBalance = erc20Token.balanceOf(address(feeCollector));

        vm.expectRevert(abi.encodeWithSelector(FeeCollectorErrors.InsufficientBalance.selector, treasurer, address(erc20Token), 10_000, oldFeeCollectorBalance, treasurer));
        vm.prank(treasurer);
        feeCollector.withdraw(treasurer, address(erc20Token), 10_000);
        assertEq(erc20Token.balanceOf(treasurer), oldTreasurerBalance);
        assertEq(erc20Token.balanceOf(address(feeCollector)), oldFeeCollectorBalance);
    }
}
