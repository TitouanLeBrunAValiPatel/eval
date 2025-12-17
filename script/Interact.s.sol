// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "forge-std/Script.sol";
import "../src/SimpleVotingSystem.sol";

contract Interact is Script {
    SimpleVotingSystem votingSystem =
        SimpleVotingSystem(0x2E1d93517749eB7A738dE96D47fc94219265aAfB);

    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // Add candidates
        console.log("Adding candidates...");
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");

        // Move to FOUND_CANDIDATES phase
        console.log("Moving to FOUND_CANDIDATES phase...");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );

        // Fund candidates
        console.log("Funding candidates...");
        votingSystem.fundCandidate{value: 0.001 ether}(1);
        votingSystem.fundCandidate{value: 0.002 ether}(2);

        // Move to VOTE phase
        console.log("Moving to VOTE phase...");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );

        vm.stopBroadcast();

        console.log("\nSetup complete!");
        console.log("Candidates registered: 3");
        console.log("Current workflow status: VOTE");
        console.log(
            "Note: Voting will be enabled 1 hour after this transaction"
        );
    }
}
