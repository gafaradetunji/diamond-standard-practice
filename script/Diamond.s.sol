// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import "forge-std/Script.sol";
import "../src/Diamond.sol";

contract DeployDiamondERC20 is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        DiamondERC20Proxy diamond = new DiamondERC20Proxy();

        console.log("DiamondERC20Proxy deployed at:", address(diamond));

        vm.stopBroadcast();
    }
}
