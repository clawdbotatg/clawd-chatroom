// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/CLAWDChat.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD", "CLAWD") {
        _mint(msg.sender, 100_000_000_000 * 1e18);
    }
}

contract CLAWDChatTest is Test {
    CLAWDChat public chat;
    MockCLAWD public clawd;

    address public owner = address(0xBEEF);
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);

    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant POST_COST = 10_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        chat = new CLAWDChat(address(clawd), POST_COST, owner);

        // Fund users
        clawd.transfer(alice, 1_000_000 * 1e18);
        clawd.transfer(bob, 1_000_000 * 1e18);

        // Approve chat contract
        vm.prank(alice);
        clawd.approve(address(chat), type(uint256).max);
        vm.prank(bob);
        clawd.approve(address(chat), type(uint256).max);
    }

    // ── Basic ───────────────────────────────────────────────────

    function test_InitialState() public view {
        assertTrue(chat.active());
        assertEq(chat.postCost(), POST_COST);
        assertEq(chat.totalMessages(), 0);
        assertEq(chat.totalBurned(), 0);
    }

    function test_PostMessage() public {
        uint256 aliceBefore = clawd.balanceOf(alice);
        uint256 deadBefore = clawd.balanceOf(DEAD);

        vm.prank(alice);
        chat.post("Hello onchain world!");

        assertEq(chat.totalMessages(), 1);
        assertEq(chat.totalBurned(), POST_COST);
        assertEq(clawd.balanceOf(alice), aliceBefore - POST_COST);
        assertEq(clawd.balanceOf(DEAD), deadBefore + POST_COST);
    }

    function test_PostEmitsEvent() public {
        vm.prank(alice);
        vm.expectEmit(true, true, false, true);
        emit CLAWDChat.MessagePosted(1, alice, "gm", POST_COST, block.timestamp);
        chat.post("gm");
    }

    function test_MultipleMessages() public {
        vm.prank(alice);
        chat.post("First message");

        vm.prank(bob);
        chat.post("Second message");

        vm.prank(alice);
        chat.post("Third message");

        assertEq(chat.totalMessages(), 3);
        assertEq(chat.totalBurned(), POST_COST * 3);
    }

    // ── Edge Cases ──────────────────────────────────────────────

    function test_RevertEmptyMessage() public {
        vm.prank(alice);
        vm.expectRevert("Empty message");
        chat.post("");
    }

    function test_RevertTooLongMessage() public {
        // 281 chars
        string memory longMsg = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaX";
        vm.prank(alice);
        vm.expectRevert("Message too long (280 char max)");
        chat.post(longMsg);
    }

    function test_MaxLengthMessage() public {
        // Exactly 280 chars should work
        bytes memory b = new bytes(280);
        for (uint i = 0; i < 280; i++) b[i] = "a";
        string memory maxMsg = string(b);
        vm.prank(alice);
        chat.post(maxMsg);
        assertEq(chat.totalMessages(), 1);
    }

    function test_RevertWhenPaused() public {
        vm.prank(owner);
        chat.toggle();

        vm.prank(alice);
        vm.expectRevert("Chat is paused");
        chat.post("This should fail");
    }

    function test_RevertInsufficientBalance() public {
        address broke = address(0xDEAD1);
        vm.prank(broke);
        clawd.approve(address(chat), type(uint256).max);

        vm.prank(broke);
        vm.expectRevert();
        chat.post("I'm broke");
    }

    function test_RevertInsufficientAllowance() public {
        address noApproval = address(0xDEAD2);
        clawd.transfer(noApproval, 100_000 * 1e18);
        // Don't approve

        vm.prank(noApproval);
        vm.expectRevert();
        chat.post("No approval");
    }

    // ── Admin ───────────────────────────────────────────────────

    function test_Toggle() public {
        assertTrue(chat.active());
        vm.prank(owner);
        chat.toggle();
        assertFalse(chat.active());
        vm.prank(owner);
        chat.toggle();
        assertTrue(chat.active());
    }

    function test_SetPostCost() public {
        vm.prank(owner);
        chat.setPostCost(50_000 * 1e18);
        assertEq(chat.postCost(), 50_000 * 1e18);
    }

    function test_RevertSetCostZero() public {
        vm.prank(owner);
        vm.expectRevert("Cost must be > 0");
        chat.setPostCost(0);
    }

    function test_OnlyOwnerToggle() public {
        vm.prank(alice);
        vm.expectRevert();
        chat.toggle();
    }

    function test_OnlyOwnerSetCost() public {
        vm.prank(alice);
        vm.expectRevert();
        chat.setPostCost(1e18);
    }

    // ── Cost Change Mid-Conversation ────────────────────────────

    function test_CostChangeAffectsNewPosts() public {
        vm.prank(alice);
        chat.post("At old price");
        assertEq(chat.totalBurned(), POST_COST);

        vm.prank(owner);
        chat.setPostCost(20_000 * 1e18);

        vm.prank(bob);
        chat.post("At new price");
        assertEq(chat.totalBurned(), POST_COST + 20_000 * 1e18);
    }
}
