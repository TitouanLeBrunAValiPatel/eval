// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "forge-std/Script.sol";
import "../src/VoteNFT.sol";
import "../src/SimpleVotingSystem.sol";

contract Deploy is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy VoteNFT
        VoteNFT voteNFT = new VoteNFT();
        console.log("VoteNFT deployed at:", address(voteNFT));

        // 2. Deploy SimpleVotingSystem with VoteNFT address
        SimpleVotingSystem votingSystem = new SimpleVotingSystem(
            address(voteNFT)
        );
        console.log("SimpleVotingSystem deployed at:", address(votingSystem));

        // 3. Transfer VoteNFT ownership to VotingSystem
        voteNFT.transferOwnership(address(votingSystem));
        console.log("VoteNFT ownership transferred to VotingSystem");

        // 4. Grant FOUNDER_ROLE to deployer (optional, can be changed)
        bytes32 FOUNDER_ROLE = keccak256("FOUNDER_ROLE");
        votingSystem.grantRole(FOUNDER_ROLE, msg.sender);
        console.log("FOUNDER_ROLE granted to deployer:", msg.sender);

        vm.stopBroadcast();

        console.log("\n=== Deployment Summary ===");
        console.log("VoteNFT:", address(voteNFT));
        console.log("VotingSystem:", address(votingSystem));
        console.log("Deployer:", msg.sender);
    }
}
