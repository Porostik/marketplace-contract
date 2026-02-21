// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {MarketplaceEvents} from "../src/interfaces/events.sol";
import {MarketplaceErrors} from "../src/interfaces/errors.sol";
import {Marketplace} from "../src/Marketplace.sol";
import {Config} from "../src/Config.sol";
import {Types} from "../src/types/MarketplaceTypes.sol";
import {FeeCollector} from "../src/FeeCollector.sol";
import {MockERC721} from "./mock/MockERC721.sol";
import {MockERC20} from "./mock/MockERC20.sol";
import {MarketplaceHarness} from "./mock/harness/Marketplace.sol";


contract MarketplaceTest is Test {
    uint256 makerPk = 0xA11CE;
    address public admin;
    address public maker;
    address public buyer;
    address public treasurer;
    MarketplaceHarness public marketplace;
    FeeCollector public feeCollector;
    Config public config;
    MockERC721 public nft;
    MockERC20 public erc20Token;
    uint256 public feeBps = 500;
    uint public nftPrice = 1 ether;
    Types.Order public order;

    function setUp() public {
        admin = makeAddr("admin");
        maker = vm.addr(makerPk);
        buyer = makeAddr("buyer");
        treasurer = makeAddr("treasurer");
        feeCollector = new FeeCollector(treasurer);
        config = new Config(address(feeCollector), admin, feeBps, 1000);
        marketplace = new MarketplaceHarness(config);
        nft = new MockERC721();
        erc20Token = new MockERC20();
        order = Types.Order(maker, address(nft), 1, address(0), nftPrice, 1, block.timestamp + 1 hours, 0);

        nft.mint(maker, 1);
        erc20Token.mint(buyer, 1_000_000);
        vm.deal(buyer, 10 ether);
    }

    function test_buy_native_happy_path() public {
        _approveNft(nftPrice);
        vm.expectEmit(true, true, true, true, address(marketplace));
        emit MarketplaceEvents.Soled(address(nft), 1, buyer, maker, nftPrice, address(0));
        _buyNative(nftPrice, order);
        assertEq(nft.ownerOf(1), buyer);
        (uint256 amount, uint256 fee) = _getAmountWithFee(nftPrice);
        assertEq(marketplace.getPendingNative(maker), amount);
        assertEq(marketplace.getPendingNative(address(feeCollector)), fee);
    }

    function test_maker_withdraw() public {
        _approveNft(nftPrice);
        uint256 balanceBefore = maker.balance;
        _buyNative(nftPrice, order);
        vm.prank(maker);
        marketplace.withdraw(address(0));
        (uint256 amount, ) = _getAmountWithFee(nftPrice);
        assertEq(maker.balance, balanceBefore + amount);
        assertEq(marketplace.getPendingNative(maker), 0);
    }

    function test_revert_wrong_price_buyer() public {
        bytes memory sig = _sign(order);

        _approveNft(nftPrice);
        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.WrongValue.selector, address(nft), 1, buyer));
        vm.prank(buyer);
        marketplace.buy{value: 0.5 ether}(order, sig);

    }

    function test_revert_with_zero_withdrawal() public {
        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.NoTokensToWithdraw.selector, address(0), maker));
        vm.prank(maker);
        marketplace.withdraw(address(0));
    }

    function test_batch_withdrawal_with_zero() public {
        uint256 oldBalance = maker.balance;
        address[] memory tokens = new address[](1);
        tokens[0] = address(0);

        vm.prank(maker);
        marketplace.batchWithdraw(tokens);
        assertEq(maker.balance, oldBalance);
    }

    function test_cancel_order() public {
        _approveNft(nftPrice);
        vm.expectEmit(true, true, true, true, address(marketplace));
        emit MarketplaceEvents.OrderCanceled(1, maker);
        vm.prank(maker);
        marketplace.cancelOrder(1);
    }

    function test_maker_cancel_approve_revert() public {
        Types.Order memory _order = _createOrder(1_000, address(erc20Token));
        bytes memory sig = _sign(_order);

        _approveNft(nftPrice);
        vm.prank(maker);
        nft.approve(address(0), 1);
        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.NeedApproval.selector, address(nft), 1, maker));
        
        marketplace.buy{value: 0}(_order, sig);
    }

    function test_maker_not_owner_revert() public {
        Types.Order memory _order = _createOrder(1_000, address(erc20Token));
        bytes memory sig = _sign(_order);

        _approveNft(nftPrice);
        vm.prank(maker);

        nft.transferFrom(maker, buyer, 1);
        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.WrongNftOwner.selector, address(nft), 1, maker));
        marketplace.buy{value: 0}(_order, sig);
    }

    function test_buy_with_erc_20() public {
        Types.Order memory _order = _createOrder(1_000, address(erc20Token));
        bytes memory sig = _sign(_order);

        _setConfigTokenApprove();
        _approveNft(1_000);

        vm.prank(buyer);
        erc20Token.approve(address(marketplace), 1_000);
        vm.prank(buyer);
        erc20Token.approve(address(marketplace), 1_000);
        vm.expectEmit(true, true, true, true, address(marketplace));
        emit MarketplaceEvents.Soled(address(nft), 1, buyer, maker, 1_000, address(erc20Token));
        vm.prank(buyer);
        marketplace.buy{value: 0}(_order, sig);

        (uint256 amount, uint256 fee) = _getAmountWithFee(1_000);

        assertEq(marketplace.getPendingERC20(maker, address(erc20Token)), amount);
        assertEq(marketplace.getPendingERC20(address(feeCollector), address(erc20Token)), fee);
    }

    function test_maker_withdraw_erc20() public {
        order.paymentToken = address(erc20Token);
        order.price = 1_000;

        uint256 oldBalance = erc20Token.balanceOf(maker);
        _setConfigTokenApprove();
        _approveNft( 1_000);
        _buyERC20(true, order, 0);

        (uint256 amount, ) = _getAmountWithFee(1_000);

        vm.prank(maker);
        marketplace.withdraw(address(erc20Token));
        assertEq(erc20Token.balanceOf(maker), oldBalance + amount);
        assertEq(marketplace.getPendingERC20(maker, address(erc20Token)), 0);
    }

    function test_revert_buy_erc20_with_value() public {
        Types.Order memory _order = _createOrder(1_000, address(erc20Token));
        bytes memory sig = _sign(_order);

        _setConfigTokenApprove();
        _approveNft(1_000);

        vm.prank(buyer);
        erc20Token.approve(address(marketplace), 1_000);
        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.WrongValue.selector, address(nft), 1, buyer));
 
        vm.prank(buyer);
        marketplace.buy{value: 1}(_order, sig);
    }

    function test_revert_buy_when_paused() public {
        bytes memory sig = _sign(order);
        _approveNft(nftPrice);
        
        _setPaused(true);

        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.MarketplacePaused.selector, buyer));
        vm.prank(buyer);
        marketplace.buy{value: nftPrice}(order, sig);
    }

    function test_revert_buy_after_listing_canceled() public {
        bytes memory sig = _sign(order);
        _approveNft(nftPrice);

        vm.prank(maker);
        marketplace.cancelOrder(1);

        vm.expectRevert(abi.encodeWithSelector(MarketplaceErrors.NonceAlreadyUsed.selector, 1, buyer));
        vm.prank(buyer);
        marketplace.buy{value: nftPrice}(order, sig);
    }

    function test_withdraw_work_with_pause() public {
        _approveNft(nftPrice);
        _buyNative(nftPrice, order);
        _setPaused(true);

        (uint256 amount, ) = _getAmountWithFee(nftPrice);

        uint256 oldBalance = maker.balance;
        vm.prank(maker);
        vm.expectEmit(true, true, true, true, address(marketplace));
        emit MarketplaceEvents.Withdraw(address(0), amount, maker);
        marketplace.withdraw(address(0));
        assertEq(maker.balance, oldBalance + amount);
    }

    function test_buy_without_approve_erc20_revert() public {
        Types.Order memory _order = _createOrder(1_000, address(erc20Token));

        _setConfigTokenApprove();
        _approveNft(1_000);

        bytes memory sig = _sign(_order);

        vm.expectRevert();
        vm.prank(buyer);
        marketplace.buy{value: 0}(_order, sig);
    }

    function _setPaused(bool paused) internal {
        vm.prank(admin);
        config.changePaused(paused);
    }

    function _setConfigTokenApprove() internal {
        address[] memory tokens = new address[](1);
        tokens[0] = address(erc20Token);
        vm.prank(admin);
        config.setTokensAllowed(tokens, true);
    }

    function _approveNft(uint256 price) internal {
        vm.prank(maker);
        nft.approve(address(marketplace), 1);
    }

    function _getAmountWithFee(uint256 amount) internal view returns (uint256, uint256) {
        uint256 fee = (amount * config.feeBps()) / 10_000;
        return (amount - fee, fee);
    }

    function _sign(Types.Order memory _order) internal view returns (bytes memory) {
        bytes32 digest = marketplace.getOrderDigest(_order);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(makerPk, digest);
        bytes memory sig = abi.encodePacked(r, s, v);

        return sig;
    }

    function _buyNative(uint256 amount, Types.Order memory _order) internal {
        bytes memory sig = _sign(_order);
        vm.prank(buyer);
        marketplace.buy{value: amount}(_order, sig);
    }

    function _buyERC20(bool approve, Types.Order memory _order, uint256 value) internal {
        bytes memory sig = _sign(_order);

        if(approve) {
            vm.prank(buyer);
            erc20Token.approve(address(marketplace), 1_000);
        }
        vm.prank(buyer);
        marketplace.buy{value: value}(_order, sig);
    }

    function _createOrder(uint256 price, address paymentToken) internal view returns (Types.Order memory) {
        return Types.Order(maker, address(nft), 1, paymentToken, price, 1, block.timestamp + 1 hours, 0);
    }
}
