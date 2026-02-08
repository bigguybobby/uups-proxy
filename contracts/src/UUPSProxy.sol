// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title UUPSProxy — Minimal upgradeable proxy (EIP-1967 + UUPS pattern)
/// @notice Delegates all calls to implementation. Only implementation can upgrade itself.

contract UUPSProxy {
    /// @dev EIP-1967 implementation slot: keccak256("eip1967.proxy.implementation") - 1
    bytes32 private constant IMPL_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    constructor(address _impl, bytes memory _data) {
        require(_impl != address(0), "zero impl");
        _setImpl(_impl);
        if (_data.length > 0) {
            (bool ok,) = _impl.delegatecall(_data);
            require(ok, "init failed");
        }
    }

    function _setImpl(address _impl) private {
        assembly { sstore(IMPL_SLOT, _impl) }
    }

    fallback() external payable {
        assembly {
            let impl := sload(IMPL_SLOT)
            calldatacopy(0, 0, calldatasize())
            let ok := delegatecall(gas(), impl, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch ok
            case 0 { revert(0, returndatasize()) }
            default { return(0, returndatasize()) }
        }
    }

    receive() external payable {}
}

/// @title UUPSUpgradeable — Base for implementation contracts
abstract contract UUPSUpgradeable {
    bytes32 private constant IMPL_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    address private _owner;
    bool private _initialized;

    event Upgraded(address indexed newImpl);

    modifier onlyOwner() {
        require(msg.sender == _owner, "not owner");
        _;
    }

    modifier initializer() {
        require(!_initialized, "already initialized");
        _initialized = true;
        _;
    }

    function initialize(address owner_) external initializer {
        require(owner_ != address(0), "zero owner");
        _owner = owner_;
    }

    function owner() public view returns (address) { return _owner; }
    function initialized() public view returns (bool) { return _initialized; }

    function upgradeTo(address newImpl) external onlyOwner {
        require(newImpl != address(0), "zero impl");
        require(newImpl.code.length > 0, "not contract");
        assembly { sstore(IMPL_SLOT, newImpl) }
        emit Upgraded(newImpl);
    }

    function implementation() public view returns (address impl) {
        assembly { impl := sload(IMPL_SLOT) }
    }
}
