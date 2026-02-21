// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ConfigErrors} from "../src/interfaces/errors.sol";
import {ConfigEvents} from "../src/interfaces/events.sol";
import {Config} from "../src/Config.sol";

contract ConfigTest is Test {
    address feeCollector = makeAddr("feeCollector");
    address admin = makeAddr("admin");
    uint256 feeBps = 10_000;

    address someAddr = makeAddr("someAddr");

    Config _config;

    function setUp() public {
        _config = new Config(feeCollector, admin, feeBps, 1000);
    }

    function test_config_init() public {
        Config config = new Config(feeCollector, admin, feeBps, 1000);
        assertEq(config.feeCollector(), feeCollector);
        assertEq(config.admin(), admin);
        assertEq(config.feeBps(), feeBps);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongInitialAdmin.selector, someAddr));
        vm.prank(someAddr);
        new Config(feeCollector, address(0), feeBps, 1000);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongFeeCollector.selector, address(0), someAddr));
        vm.prank(someAddr);
        new Config(address(0), feeCollector, feeBps, 1000);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongBps.selector, 11_000, someAddr));
        vm.prank(someAddr);
        new Config(admin, feeCollector, 11_000, 1000);
    }

    function test_set_fee_bps() public {
        vm.expectEmit(true, true, true, true, address(_config));
        emit ConfigEvents.FeeBpsChanged(feeBps, 5_000, admin);
        vm.prank(admin);
        _config.setFeeBps(5_000);
        assertEq(_config.feeBps(), 5_000);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongBps.selector, 11_000, admin));
        vm.prank(admin);
        new Config(admin, feeCollector, 11_000, 1000);
    }

    function test_change_paused() public {
        vm.expectEmit(true, true, true, true, address(_config));
        emit ConfigEvents.PauseChanged(admin, true);
        vm.prank(admin);
        _config.changePaused(true);
        assertEq(_config.paused(), true);
    }

    function test_set_tokens_allowed() public {
        address someToken = makeAddr("someToken");
        address[] memory tokens = new address[](1);
        tokens[0] = someToken;

        vm.expectEmit(true, true, true, true, address(_config));
        emit ConfigEvents.TokenAllowedChanged(someToken, true, admin);
        vm.prank(admin);
        _config.setTokensAllowed(tokens, true);
        assertEq(_config.isTokenAllowed(someToken), true);

        vm.expectEmit(true, true, true, true, address(_config));
        emit ConfigEvents.TokenAllowedChanged(someToken, false, admin);
        vm.prank(admin);
        _config.setTokensAllowed(tokens, false);
        assertEq(_config.isTokenAllowed(someToken), false);

        tokens[0] = address(0);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongAllowedToken.selector, address(0)));
        vm.prank(admin);
        _config.setTokensAllowed(tokens, false);
        assertEq(_config.isTokenAllowed(address(0)), false);
    }

    function test_only_admin_revert() public {
        address someToken = makeAddr("someToken");
        address[] memory tokens = new address[](1);
        tokens[0] = someToken;

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongAdmin.selector, someAddr));
        vm.prank(someAddr);
        _config.setTokensAllowed(tokens, false);
        assertEq(_config.isTokenAllowed(address(0)), false);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongAdmin.selector, someAddr));
        vm.prank(someAddr);
        _config.changePaused(true);
        assertEq(_config.paused(), false);

        vm.expectRevert(abi.encodeWithSelector(ConfigErrors.WrongAdmin.selector, someAddr));
        vm.prank(someAddr);
        _config.setFeeBps(5_000);
        assertEq(_config.feeBps(), 10_000);
    }
}
