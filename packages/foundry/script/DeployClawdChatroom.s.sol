// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import "../contracts/CLAWDChat.sol";

contract DeployClawdChatroom is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        // CLAWD token on Base
        address clawdToken = 0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07;

        // 10,000 CLAWD per message (18 decimals)
        uint256 postCost = 10_000 * 1e18;

        // Owner = Clawd's main wallet
        address owner = 0x11ce532845cE0eAcdA41f72FDc1C88c335981442;

        CLAWDChat chat = new CLAWDChat(clawdToken, postCost, owner);

        console.logString(string.concat("CLAWDChat deployed at: ", vm.toString(address(chat))));
    }
}
