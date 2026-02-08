// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/UUPSProxy.sol";

contract BoxV1 is UUPSUpgradeable {
    uint256 public value;
    function setValue(uint256 v) external { value = v; }
    function version() external pure returns (uint256) { return 1; }
}

contract BoxV2 is UUPSUpgradeable {
    uint256 public value;
    function setValue(uint256 v) external { value = v * 2; }
    function version() external pure returns (uint256) { return 2; }
    function newFunction() external pure returns (string memory) { return "v2"; }
}

contract UUPSProxyTest is Test {
    UUPSProxy proxy;
    BoxV1 implV1;
    BoxV2 implV2;
    address alice = makeAddr("alice");

    function setUp() public {
        implV1 = new BoxV1();
        bytes memory initData = abi.encodeCall(UUPSUpgradeable.initialize, (address(this)));
        proxy = new UUPSProxy(address(implV1), initData);
        implV2 = new BoxV2();
    }

    function _box() internal view returns (BoxV1) { return BoxV1(address(proxy)); }

    // ─── Proxy ───────────────────────────────────────────────────────

    function test_proxy_delegatesToImpl() public {
        _box().setValue(42);
        assertEq(_box().value(), 42);
    }

    function test_proxy_version() public view {
        assertEq(_box().version(), 1);
    }

    function test_proxy_owner() public view {
        assertEq(_box().owner(), address(this));
    }

    function test_proxy_initialized() public view {
        assertTrue(_box().initialized());
    }

    function test_proxy_zeroImpl() public {
        vm.expectRevert("zero impl");
        new UUPSProxy(address(0), "");
    }

    function test_proxy_noInitData() public {
        UUPSProxy p = new UUPSProxy(address(implV1), "");
        BoxV1 b = BoxV1(address(p));
        assertFalse(b.initialized());
    }

    function test_proxy_receivesETH() public {
        (bool ok,) = address(proxy).call{value: 1 ether}("");
        assertTrue(ok);
        assertEq(address(proxy).balance, 1 ether);
    }

    // ─── Upgrade ─────────────────────────────────────────────────────

    function test_upgrade() public {
        _box().setValue(42);
        assertEq(_box().value(), 42);

        _box().upgradeTo(address(implV2));

        // v2 doubles values
        BoxV2 b2 = BoxV2(address(proxy));
        assertEq(b2.version(), 2);
        assertEq(b2.value(), 42); // state preserved
        b2.setValue(10);
        assertEq(b2.value(), 20); // doubled

        assertEq(keccak256(bytes(b2.newFunction())), keccak256(bytes("v2")));
    }

    function test_upgrade_notOwner() public {
        vm.prank(alice);
        vm.expectRevert("not owner");
        _box().upgradeTo(address(implV2));
    }

    function test_upgrade_zeroImpl() public {
        vm.expectRevert("zero impl");
        _box().upgradeTo(address(0));
    }

    function test_upgrade_notContract() public {
        vm.expectRevert("not contract");
        _box().upgradeTo(alice);
    }

    function test_implementation() public view {
        assertEq(_box().implementation(), address(implV1));
    }

    function test_implementation_afterUpgrade() public {
        _box().upgradeTo(address(implV2));
        assertEq(BoxV2(address(proxy)).implementation(), address(implV2));
    }

    // ─── Initialize ──────────────────────────────────────────────────

    function test_initialize_cannotReinit() public {
        vm.expectRevert("already initialized");
        _box().initialize(alice);
    }

    function test_initialize_zeroOwner() public {
        UUPSProxy p = new UUPSProxy(address(implV1), "");
        vm.expectRevert("zero owner");
        BoxV1(address(p)).initialize(address(0));
    }
}
