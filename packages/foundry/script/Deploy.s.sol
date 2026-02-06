//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import { DeployClawdChatroom } from "./DeployClawdChatroom.s.sol";

contract DeployScript is ScaffoldETHDeploy {
  function run() external {
    DeployClawdChatroom deployChatroom = new DeployClawdChatroom();
    deployChatroom.run();
  }
}
