// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDChat
 * @notice Token-gated onchain chatroom. Burn $CLAWD to post messages.
 *         Anyone can read (events are public). Only CLAWD burners can write.
 *         Creates a high-signal, spam-resistant communication channel.
 *
 *         Messages are stored as events — cheap, permanent, readable by anyone.
 */
contract CLAWDChat is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ── Immutables ──────────────────────────────────────────────
    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    // ── State ───────────────────────────────────────────────────
    uint256 public postCost;          // CLAWD burned per message
    uint256 public totalMessages;     // total messages posted
    uint256 public totalBurned;       // total CLAWD burned via chat
    bool public active;               // admin can pause

    // ── Events ──────────────────────────────────────────────────
    event MessagePosted(
        uint256 indexed messageId,
        address indexed sender,
        string content,
        uint256 cost,
        uint256 timestamp
    );
    event PostCostUpdated(uint256 newCost);
    event Toggled(bool active);

    // ── Constructor ─────────────────────────────────────────────
    constructor(
        address _clawd,
        uint256 _postCost,
        address _owner
    ) Ownable(_owner) {
        clawd = IERC20(_clawd);
        postCost = _postCost;
        active = true;
    }

    // ── Public: Post ────────────────────────────────────────────
    /**
     * @notice Post a message to the chatroom. Burns postCost CLAWD.
     * @param content The message text (max 280 chars)
     */
    function post(string calldata content) external nonReentrant {
        require(active, "Chat is paused");
        require(bytes(content).length > 0, "Empty message");
        require(bytes(content).length <= 280, "Message too long (280 char max)");

        // Burn CLAWD by sending to dead address
        clawd.safeTransferFrom(msg.sender, DEAD, postCost);

        totalMessages++;
        totalBurned += postCost;

        emit MessagePosted(
            totalMessages,
            msg.sender,
            content,
            postCost,
            block.timestamp
        );
    }

    // ── Admin ───────────────────────────────────────────────────
    function setPostCost(uint256 _newCost) external onlyOwner {
        require(_newCost > 0, "Cost must be > 0");
        postCost = _newCost;
        emit PostCostUpdated(_newCost);
    }

    function toggle() external onlyOwner {
        active = !active;
        emit Toggled(active);
    }
}
