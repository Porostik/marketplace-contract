// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {Script} from "forge-std/Script.sol";
import {IConfig} from "../src/interfaces/IConfig.sol";
import {Config} from "../src/Config.sol"; 
import {FeeCollector} from "../src/FeeCollector.sol"; 
import {Marketplace} from "../src/Marketplace.sol";
import "forge-std/console.sol";

contract Deploy is Script {
    function run() public {
        uint256 deployer = vm.envUint("DEPLOYER_PK");
        vm.startBroadcast(deployer);

        uint256 feeBps = vm.envUint("FEE_BPS");
        uint256 royaltyMaxBps = vm.envUint("ROYALTY_MAX_BPS");

        address admin = vm.envAddress("ADMIN_ADDRESS");
        address feeCollectorTreasurer = vm.envAddress("FEE_COLLECTOR_TREASURER");

        FeeCollector feeCollector = new FeeCollector(feeCollectorTreasurer);
        Config config = new Config(address(feeCollector), admin, feeBps, royaltyMaxBps);

        Marketplace impl = new Marketplace();

        bytes memory initData = abi.encodeCall(
            impl.initialize, 
            IConfig(address(config))
        );

        ERC1967Proxy proxy = new ERC1967Proxy(address(impl), initData);

        vm.stopBroadcast();

        console.log("Config:", address(config));
        console.log("FeeCollector:", address(feeCollector));
        console.log("Impl:", address(impl));
        console.log("Proxy:", address(proxy));
    }
}
