// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {Script} from "forge-std/Script.sol";
import {Collection} from "../src/Collection.sol";
import "forge-std/console.sol";

contract DeployNftCollection is Script {
    function run() public {
        uint256 deployer = vm.envUint("DEPLOYER_PK");
        vm.startBroadcast(deployer);

        Collection collection = new Collection(vm.addr(deployer), "Pixel Landscapes", "PXL");

        string[] memory uris = new string[](5);

        uris[0] = vm.envString("NFT_URI_1");
        uris[1] = vm.envString("NFT_URI_2");
        uris[2] = vm.envString("NFT_URI_3");
        uris[3] = vm.envString("NFT_URI_4");
        uris[4] = vm.envString("NFT_URI_5");

        collection.batchMint(vm.addr(deployer), uris);

        vm.stopBroadcast();

        console.log("Collection:", address(collection));
    }
}
