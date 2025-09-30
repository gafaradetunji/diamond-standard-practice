// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

interface IDiamondLoupe {
    struct Facet {
        address facetAddress;
        bytes4[] functionSelectors;
    }

    function facets() external view returns (Facet[] memory facets_);

    function facetFunctionSelectors(
        address _facet
    ) external view returns (bytes4[] memory facetFunctionSelectors_);

    function facetAddresses()
        external
        view
        returns (address[] memory facetAddresses_);

    function facetAddress(
        bytes4 _functionSelector
    ) external view returns (address facetAddress_);
}

interface IDiamond {
    enum FacetCutAction {
        Add,
        Replace,
        Remove
    }

    struct FacetCut {
        address facetAddress;
        FacetCutAction action;
        bytes4[] functionSelectors;
    }

    event DiamondCut(FacetCut[] _diamondCut, address _init, bytes _calldata);
}

library LibDiamondERC20 {
    bytes32 constant ERC20_STORAGE_POSITION =
        keccak256(abi.encode(uint256(keccak256("diamond.erc20.storage")) - 1)) &
            ~bytes32(uint256(0xff));

    struct ERC20Storage {
        mapping(address => uint256) balances;
        mapping(address => mapping(address => uint256)) allowances;
        uint256 totalSupply;
        string name;
        string symbol;
    }

    function erc20Storage() internal pure returns (ERC20Storage storage es) {
        bytes32 position = ERC20_STORAGE_POSITION;
        assembly {
            es.slot := position
        }
    }
}

contract ERC20Facet {
    using LibDiamondERC20 for *;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(
        address indexed owner,
        address indexed spender,
        uint256 value
    );

    function name() external view returns (string memory) {
        return LibDiamondERC20.erc20Storage().name;
    }

    function symbol() external view returns (string memory) {
        return LibDiamondERC20.erc20Storage().symbol;
    }

    function decimals() external pure returns (uint8) {
        return 18;
    }

    function totalSupply() external view returns (uint256) {
        return LibDiamondERC20.erc20Storage().totalSupply;
    }

    function balanceOf(address account) external view returns (uint256) {
        return LibDiamondERC20.erc20Storage().balances[account];
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function allowance(
        address owner,
        address spender
    ) external view returns (uint256) {
        return LibDiamondERC20.erc20Storage().allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool) {
        LibDiamondERC20.ERC20Storage storage es = LibDiamondERC20
            .erc20Storage();

        uint256 currentAllowance = es.allowances[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");

        unchecked {
            _approve(from, msg.sender, currentAllowance - amount);
        }

        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero address");
        require(to != address(0), "ERC20: transfer to zero address");

        LibDiamondERC20.ERC20Storage storage es = LibDiamondERC20
            .erc20Storage();

        uint256 fromBalance = es.balances[from];
        require(
            fromBalance >= amount,
            "ERC20: transfer amount exceeds balance"
        );

        unchecked {
            es.balances[from] = fromBalance - amount;
            es.balances[to] += amount;
        }

        emit Transfer(from, to, amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from zero address");
        require(spender != address(0), "ERC20: approve to zero address");

        LibDiamondERC20.erc20Storage().allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
}

contract MintFacet {
    using LibDiamondERC20 for *;

    event Transfer(address indexed from, address indexed to, uint256 value);

    function mint(address to, uint256 amount) external {
        require(to != address(0), "ERC20: mint to zero address");

        LibDiamondERC20.ERC20Storage storage es = LibDiamondERC20
            .erc20Storage();

        es.totalSupply += amount;
        unchecked {
            es.balances[to] += amount;
        }

        emit Transfer(address(0), to, amount);
    }
}

contract DiamondERC20Proxy is IDiamond, IDiamondLoupe {
    address public immutable ERC20_FACET;
    address public immutable MINT_FACET;

    constructor() {
        ERC20_FACET = address(new ERC20Facet());
        MINT_FACET = address(new MintFacet());

        LibDiamondERC20.ERC20Storage storage es = LibDiamondERC20
            .erc20Storage();
        es.name = "Diamond Token";
        es.symbol = "DMD";

        FacetCut[] memory cuts = new FacetCut[](3);

        bytes4[] memory erc20Selectors = new bytes4[](9);
        erc20Selectors[0] = ERC20Facet.name.selector;
        erc20Selectors[1] = ERC20Facet.symbol.selector;
        erc20Selectors[2] = ERC20Facet.decimals.selector;
        erc20Selectors[3] = ERC20Facet.totalSupply.selector;
        erc20Selectors[4] = ERC20Facet.balanceOf.selector;
        erc20Selectors[5] = ERC20Facet.transfer.selector;
        erc20Selectors[6] = ERC20Facet.allowance.selector;
        erc20Selectors[7] = ERC20Facet.approve.selector;
        erc20Selectors[8] = ERC20Facet.transferFrom.selector;

        cuts[0] = FacetCut({
            facetAddress: ERC20_FACET,
            action: FacetCutAction.Add,
            functionSelectors: erc20Selectors
        });

        bytes4[] memory mintSelectors = new bytes4[](1);
        mintSelectors[0] = MintFacet.mint.selector;

        cuts[1] = FacetCut({
            facetAddress: MINT_FACET,
            action: FacetCutAction.Add,
            functionSelectors: mintSelectors
        });

        bytes4[] memory loupeSelectors = new bytes4[](4);
        loupeSelectors[0] = IDiamondLoupe.facets.selector;
        loupeSelectors[1] = IDiamondLoupe.facetFunctionSelectors.selector;
        loupeSelectors[2] = IDiamondLoupe.facetAddresses.selector;
        loupeSelectors[3] = IDiamondLoupe.facetAddress.selector;

        cuts[2] = FacetCut({
            facetAddress: address(this),
            action: FacetCutAction.Add,
            functionSelectors: loupeSelectors
        });

        emit DiamondCut(cuts, address(0), "");
    }

    function facetAddress(
        bytes4 _functionSelector
    ) external view override returns (address facetAddress_) {
        if (
            _functionSelector == ERC20Facet.name.selector ||
            _functionSelector == ERC20Facet.symbol.selector ||
            _functionSelector == ERC20Facet.decimals.selector ||
            _functionSelector == ERC20Facet.totalSupply.selector ||
            _functionSelector == ERC20Facet.balanceOf.selector ||
            _functionSelector == ERC20Facet.transfer.selector ||
            _functionSelector == ERC20Facet.allowance.selector ||
            _functionSelector == ERC20Facet.approve.selector ||
            _functionSelector == ERC20Facet.transferFrom.selector
        ) {
            return ERC20_FACET;
        }

        if (_functionSelector == MintFacet.mint.selector) {
            return MINT_FACET;
        }

        if (
            _functionSelector == IDiamondLoupe.facets.selector ||
            _functionSelector ==
            IDiamondLoupe.facetFunctionSelectors.selector ||
            _functionSelector == IDiamondLoupe.facetAddresses.selector ||
            _functionSelector == IDiamondLoupe.facetAddress.selector
        ) {
            return address(this);
        }

        return address(0);
    }

    function facetAddresses()
        external
        view
        override
        returns (address[] memory facetAddresses_)
    {
        facetAddresses_ = new address[](3);
        facetAddresses_[0] = ERC20_FACET;
        facetAddresses_[1] = MINT_FACET;
        facetAddresses_[2] = address(this);
    }

    function facetFunctionSelectors(
        address _facet
    ) external view override returns (bytes4[] memory facetFunctionSelectors_) {
        if (_facet == ERC20_FACET) {
            facetFunctionSelectors_ = new bytes4[](9);
            facetFunctionSelectors_[0] = ERC20Facet.name.selector;
            facetFunctionSelectors_[1] = ERC20Facet.symbol.selector;
            facetFunctionSelectors_[2] = ERC20Facet.decimals.selector;
            facetFunctionSelectors_[3] = ERC20Facet.totalSupply.selector;
            facetFunctionSelectors_[4] = ERC20Facet.balanceOf.selector;
            facetFunctionSelectors_[5] = ERC20Facet.transfer.selector;
            facetFunctionSelectors_[6] = ERC20Facet.allowance.selector;
            facetFunctionSelectors_[7] = ERC20Facet.approve.selector;
            facetFunctionSelectors_[8] = ERC20Facet.transferFrom.selector;
        } else if (_facet == MINT_FACET) {
            facetFunctionSelectors_ = new bytes4[](1);
            facetFunctionSelectors_[0] = MintFacet.mint.selector;
        } else if (_facet == address(this)) {
            facetFunctionSelectors_ = new bytes4[](4);
            facetFunctionSelectors_[0] = IDiamondLoupe.facets.selector;
            facetFunctionSelectors_[1] = IDiamondLoupe
                .facetFunctionSelectors
                .selector;
            facetFunctionSelectors_[2] = IDiamondLoupe.facetAddresses.selector;
            facetFunctionSelectors_[3] = IDiamondLoupe.facetAddress.selector;
        } else {
            facetFunctionSelectors_ = new bytes4[](0);
        }
    }

    function facets() external view override returns (Facet[] memory facets_) {
        facets_ = new Facet[](3);

        facets_[0].facetAddress = ERC20_FACET;
        facets_[0].functionSelectors = new bytes4[](9);
        facets_[0].functionSelectors[0] = ERC20Facet.name.selector;
        facets_[0].functionSelectors[1] = ERC20Facet.symbol.selector;
        facets_[0].functionSelectors[2] = ERC20Facet.decimals.selector;
        facets_[0].functionSelectors[3] = ERC20Facet.totalSupply.selector;
        facets_[0].functionSelectors[4] = ERC20Facet.balanceOf.selector;
        facets_[0].functionSelectors[5] = ERC20Facet.transfer.selector;
        facets_[0].functionSelectors[6] = ERC20Facet.allowance.selector;
        facets_[0].functionSelectors[7] = ERC20Facet.approve.selector;
        facets_[0].functionSelectors[8] = ERC20Facet.transferFrom.selector;

        facets_[1].facetAddress = MINT_FACET;
        facets_[1].functionSelectors = new bytes4[](1);
        facets_[1].functionSelectors[0] = MintFacet.mint.selector;

        facets_[2].facetAddress = address(this);
        facets_[2].functionSelectors = new bytes4[](4);
        facets_[2].functionSelectors[0] = IDiamondLoupe.facets.selector;
        facets_[2].functionSelectors[1] = IDiamondLoupe
            .facetFunctionSelectors
            .selector;
        facets_[2].functionSelectors[2] = IDiamondLoupe.facetAddresses.selector;
        facets_[2].functionSelectors[3] = IDiamondLoupe.facetAddress.selector;
    }

    fallback() external payable {
        address facet;

        bytes4 selector = msg.sig;

        if (
            selector == ERC20Facet.name.selector ||
            selector == ERC20Facet.symbol.selector ||
            selector == ERC20Facet.decimals.selector ||
            selector == ERC20Facet.totalSupply.selector ||
            selector == ERC20Facet.balanceOf.selector ||
            selector == ERC20Facet.transfer.selector ||
            selector == ERC20Facet.allowance.selector ||
            selector == ERC20Facet.approve.selector ||
            selector == ERC20Facet.transferFrom.selector
        ) {
            facet = ERC20_FACET;
        } else if (selector == MintFacet.mint.selector) {
            facet = MINT_FACET;
        }

        require(facet != address(0), "Diamond: Function does not exist");

        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), facet, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 {
                revert(0, returndatasize())
            }
            default {
                return(0, returndatasize())
            }
        }
    }

    receive() external payable {}
}
