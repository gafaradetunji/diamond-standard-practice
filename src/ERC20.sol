// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

interface IDiamondERC20 is IERC20, IERC20Metadata {
    function mint(address to, uint256 amount) external;
}

contract DiamondErc20 is ERC20, IDiamondERC20 {
    constructor() ERC20("Diamond Token", "DMD") {}

    function mint(address to, uint256 amount) public {
        require(amount <= 1000 ether, "Mint cap is 1000 tokens per call");
        _mint(to, amount);
    }
}
