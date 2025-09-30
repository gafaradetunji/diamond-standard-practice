// // SPDX-License-Identifier: MIT
// pragma solidity 0.8.30;

// import "forge-std/Test.sol";
// import '../src/Diamond.sol';

// contract DiamondERC20Test is Test {
//     DiamondERC20Proxy public diamond;
    
//     address public alice = address(0x1);
//     address public bob = address(0x2);

//     // Events to test
//     event Transfer(address indexed from, address indexed to, uint256 value);
//     event Approval(address indexed owner, address indexed spender, uint256 value);
//     event DiamondCut(IDiamond.FacetCut[] _diamondCut, address _init, bytes _calldata);

//     function setUp() public {
//         // Deploy diamond - should emit DiamondCut event
//         vm.expectEmit(false, false, false, false);
//         emit DiamondCut(new IDiamond.FacetCut[](0), address(0), "");
        
//         diamond = new DiamondERC20Proxy();
//     }

//     // ============================================
//     // DIAMOND LOUPE TESTS
//     // ============================================

//     function testFacetAddresses() public view {
//         address[] memory facetAddresses = IDiamondLoupe(address(diamond)).facetAddresses();
        
//         assertEq(facetAddresses.length, 3, "Should have 3 facets");
//         assertEq(facetAddresses[0], diamond.ERC20_FACET(), "First facet should be ERC20Facet");
//         assertEq(facetAddresses[1], diamond.MINT_FACET(), "Second facet should be MintFacet");
//         assertEq(facetAddresses[2], address(diamond), "Third facet should be diamond itself");
//     }

//     function testFacetAddress() public view {
//         // Test ERC20 function selectors
//         assertEq(
//             IDiamondLoupe(address(diamond)).facetAddress(ERC20Facet.transfer.selector),
//             diamond.ERC20_FACET(),
//             "transfer selector should map to ERC20Facet"
//         );
        
//         assertEq(
//             IDiamondLoupe(address(diamond)).facetAddress(MintFacet.mint.selector),
//             diamond.MINT_FACET(),
//             "mint selector should map to MintFacet"
//         );

//         assertEq(
//             IDiamondLoupe(address(diamond)).facetAddress(IDiamondLoupe.facets.selector),
//             address(diamond),
//             "facets selector should map to diamond"
//         );

//         // Test non-existent selector
//         assertEq(
//             IDiamondLoupe(address(diamond)).facetAddress(bytes4(0x12345678)),
//             address(0),
//             "Unknown selector should return address(0)"
//         );
//     }

//     function testFacetFunctionSelectors() public view {
//         // Test ERC20 Facet
//         bytes4[] memory erc20Selectors = IDiamondLoupe(address(diamond)).facetFunctionSelectors(diamond.ERC20_FACET());
//         assertEq(erc20Selectors.length, 9, "ERC20Facet should have 9 selectors");
//         assertEq(erc20Selectors[0], ERC20Facet.name.selector);
//         assertEq(erc20Selectors[5], ERC20Facet.transfer.selector);

//         // Test Mint Facet
//         bytes4[] memory mintSelectors = IDiamondLoupe(address(diamond)).facetFunctionSelectors(diamond.MINT_FACET());
//         assertEq(mintSelectors.length, 1, "MintFacet should have 1 selector");
//         assertEq(mintSelectors[0], MintFacet.mint.selector);

//         // Test Diamond Loupe
//         bytes4[] memory loupeSelectors = IDiamondLoupe(address(diamond)).facetFunctionSelectors(address(diamond));
//         assertEq(loupeSelectors.length, 4, "Diamond should have 4 loupe selectors");
//     }

//     function testFacets() public view {
//         IDiamondLoupe.Facet[] memory facets = IDiamondLoupe(address(diamond)).facets();
        
//         assertEq(facets.length, 3, "Should have 3 facets");
        
//         // Verify ERC20 Facet
//         assertEq(facets[0].facetAddress, diamond.ERC20_FACET());
//         assertEq(facets[0].functionSelectors.length, 9);
        
//         // Verify Mint Facet
//         assertEq(facets[1].facetAddress, diamond.MINT_FACET());
//         assertEq(facets[1].functionSelectors.length, 1);
        
//         // Verify Loupe Facet
//         assertEq(facets[2].facetAddress, address(diamond));
//         assertEq(facets[2].functionSelectors.length, 4);
//     }

//     // ============================================
//     // ERC20 FUNCTIONALITY TESTS
//     // ============================================

//     function testERC20Metadata() public view {
//         // Using low-level call to test through proxy
//         (bool success, bytes memory data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.name.selector)
//         );
//         assertTrue(success, "name() should succeed");
//         assertEq(abi.decode(data, (string)), "Diamond Token");

//         (success, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.symbol.selector)
//         );
//         assertTrue(success, "symbol() should succeed");
//         assertEq(abi.decode(data, (string)), "DMD");

//         (success, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.decimals.selector)
//         );
//         assertTrue(success, "decimals() should succeed");
//         assertEq(abi.decode(data, (uint8)), 18);
//     }

//     function testMint() public {
//         // Expect Transfer event
//         vm.expectEmit(true, true, false, true);
//         emit Transfer(address(0), alice, 1000 ether);
        
//         // Mint tokens
//         (bool success,) = address(diamond).call(
//             abi.encodeWithSelector(MintFacet.mint.selector, alice, 1000 ether)
//         );
//         assertTrue(success, "mint should succeed");

//         // Verify balance
//         (success, bytes memory data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.balanceOf.selector, alice)
//         );
//         assertTrue(success, "balanceOf should succeed");
//         assertEq(abi.decode(data, (uint256)), 1000 ether);

//         // Verify total supply
//         (success, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.totalSupply.selector)
//         );
//         assertTrue(success, "totalSupply should succeed");
//         assertEq(abi.decode(data, (uint256)), 1000 ether);
//     }

//     function testTransfer() public {
//         // Mint tokens to alice
//         (bool success,) = address(diamond).call(
//             abi.encodeWithSelector(MintFacet.mint.selector, alice, 1000 ether)
//         );
//         assertTrue(success);

//         // Transfer from alice to bob
//         vm.prank(alice);
//         vm.expectEmit(true, true, false, true);
//         emit Transfer(alice, bob, 300 ether);
        
//         (success,) = address(diamond).call(
//             abi.encodeWithSelector(ERC20Facet.transfer.selector, bob, 300 ether)
//         );
//         assertTrue(success, "transfer should succeed");

//         // Verify balances
//         (, bytes memory data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.balanceOf.selector, alice)
//         );
//         assertEq(abi.decode(data, (uint256)), 700 ether);

//         (, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.balanceOf.selector, bob)
//         );
//         assertEq(abi.decode(data, (uint256)), 300 ether);
//     }

//     function testApproveAndTransferFrom() public {
//         // Mint tokens to alice
//         (bool success,) = address(diamond).call(
//             abi.encodeWithSelector(MintFacet.mint.selector, alice, 1000 ether)
//         );
//         assertTrue(success);

//         // Alice approves bob
//         vm.prank(alice);
//         vm.expectEmit(true, true, false, true);
//         emit Approval(alice, bob, 500 ether);
        
//         (success,) = address(diamond).call(
//             abi.encodeWithSelector(ERC20Facet.approve.selector, bob, 500 ether)
//         );
//         assertTrue(success, "approve should succeed");

//         // Verify allowance
//         (, bytes memory data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.allowance.selector, alice, bob)
//         );
//         assertEq(abi.decode(data, (uint256)), 500 ether);

//         // Bob transfers from alice
//         vm.prank(bob);
//         vm.expectEmit(true, true, false, true);
//         emit Transfer(alice, bob, 200 ether);
        
//         (success,) = address(diamond).call(
//             abi.encodeWithSelector(ERC20Facet.transferFrom.selector, alice, bob, 200 ether)
//         );
//         assertTrue(success, "transferFrom should succeed");

//         // Verify balances and allowance
//         (, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.balanceOf.selector, alice)
//         );
//         assertEq(abi.decode(data, (uint256)), 800 ether);

//         (, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.balanceOf.selector, bob)
//         );
//         assertEq(abi.decode(data, (uint256)), 200 ether);

//         (, data) = address(diamond).staticcall(
//             abi.encodeWithSelector(ERC20Facet.allowance.selector, alice, bob)
//         );
//         assertEq(abi.decode(data, (uint256)), 300 ether);
//     }

//     function testTransferFailsWithInsufficientBalance() public {
//         // Mint tokens to alice
//         (bool success,) = address(diamond).call(
//             abi.encodeWithSelector(MintFacet.mint.selector, alice, 100 ether)
//         );
//         assertTrue(success);

//         // Try to transfer more than balance
//         vm.prank(alice);
//         (success,) = address(diamond).call(
//             abi.encodeWithSelector(ERC20Facet.transfer.selector, bob, 200 ether)
//         );
//         assertFalse(success, "transfer should fail with insufficient balance");
//     }

//     function testTransferFromFailsWithInsufficientAllowance() public {
//         // Mint tokens to alice
//         (bool success,) = address(diamond).call(
//             abi.encodeWithSelector(MintFacet.mint.selector, alice, 1000 ether)
//         );
//         assertTrue(success);

//         // Alice approves bob for 100
//         vm.prank(alice);
//         (success,) = address(diamond).call(
//             abi.encodeWithSelector(ERC20Facet.approve.selector, bob, 100 ether)
//         );
//         assertTrue(success);

//         // Bob tries to transfer 200
//         vm.prank(bob);
//         (success,) = address(diamond).call(
//             abi.encodeWithSelector(ERC20Facet.transferFrom.selector, alice, bob, 200 ether)
//         );
//         assertFalse(success, "transferFrom should fail with insufficient allowance");
//     }

//     function testNonExistentFunctionReverts() public {
//         // Call a non-existent function
//         (bool success,) = address(diamond).call(
//             abi.encodeWithSelector(bytes4(0x12345678))
//         );
//         assertFalse(success, "Non-existent function should revert");
//     }
// }