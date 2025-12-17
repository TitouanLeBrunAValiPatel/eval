// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "forge-std/Test.sol";
import "../src/SimpleVotingSystem.sol";
import "../src/VoteNFT.sol";

contract VotingSystemTest is Test {
    SimpleVotingSystem public votingSystem;
    VoteNFT public voteNFT;

    address admin = address(1);
    address founder1 = address(2);
    address founder2 = address(3);
    address voter1 = address(4);
    address voter2 = address(5);
    address voter3 = address(6);
    address unauthorized = address(7);

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant FOUNDER_ROLE = keccak256("FOUNDER_ROLE");

    function setUp() public {
        // Deploy contracts as admin
        vm.startPrank(admin);
        voteNFT = new VoteNFT();
        votingSystem = new SimpleVotingSystem(address(voteNFT));

        // Transfer NFT ownership to voting system
        voteNFT.transferOwnership(address(votingSystem));

        // Grant founder roles
        votingSystem.grantRole(FOUNDER_ROLE, founder1);
        votingSystem.grantRole(FOUNDER_ROLE, founder2);
        vm.stopPrank();

        // Fund test accounts
        vm.deal(founder1, 10 ether);
        vm.deal(founder2, 10 ether);
        vm.deal(voter1, 1 ether);
        vm.deal(voter2, 1 ether);
        vm.deal(voter3, 1 ether);
    }

    // ============ Deployment Tests ============

    function testInitialState() public view {
        assertEq(
            uint(votingSystem.workflowStatus()),
            uint(SimpleVotingSystem.WorkflowStatus.REGISTER_CANDIDATES)
        );
        assertEq(votingSystem.getCandidatesCount(), 0);
        assertTrue(votingSystem.hasRole(ADMIN_ROLE, admin));
    }

    function testVoteNFTOwnership() public view {
        assertEq(voteNFT.owner(), address(votingSystem));
    }

    // ============ Access Control Tests ============

    function testOnlyAdminCanAddCandidate() public {
        vm.prank(admin);
        votingSystem.addCandidate("Alice");
        assertEq(votingSystem.getCandidatesCount(), 1);
    }

    function testNonAdminCannotAddCandidate() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        votingSystem.addCandidate("Alice");
    }

    function testOnlyAdminCanChangeWorkflow() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        assertEq(
            uint(votingSystem.workflowStatus()),
            uint(SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES)
        );
        vm.stopPrank();
    }

    function testNonAdminCannotChangeWorkflow() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
    }

    function testOnlyFounderCanFund() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        vm.stopPrank();

        vm.prank(founder1);
        votingSystem.fundCandidate{value: 1 ether}(1);
        assertEq(votingSystem.getCandidateFunds(1), 1 ether);
    }

    function testNonFounderCannotFund() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        vm.stopPrank();

        vm.deal(unauthorized, 2 ether);
        vm.prank(unauthorized);
        vm.expectRevert();
        votingSystem.fundCandidate{value: 1 ether}(1);
    }

    // ============ Workflow State Tests ============

    function testCannotSkipWorkflowPhases() public {
        vm.startPrank(admin);
        vm.expectRevert("Cannot skip workflow phases");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();
    }

    function testCannotChangeToSameStatus() public {
        vm.prank(admin);
        vm.expectRevert("Already in this status");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.REGISTER_CANDIDATES
        );
    }

    function testWorkflowProgression() public {
        vm.startPrank(admin);

        // Add candidate
        votingSystem.addCandidate("Alice");
        assertEq(
            uint(votingSystem.workflowStatus()),
            uint(SimpleVotingSystem.WorkflowStatus.REGISTER_CANDIDATES)
        );

        // Move to FOUND_CANDIDATES
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        assertEq(
            uint(votingSystem.workflowStatus()),
            uint(SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES)
        );

        // Move to VOTE
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        assertEq(
            uint(votingSystem.workflowStatus()),
            uint(SimpleVotingSystem.WorkflowStatus.VOTE)
        );
        assertTrue(votingSystem.voteStartTime() > 0);

        // Move to COMPLETED
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.COMPLETED
        );
        assertEq(
            uint(votingSystem.workflowStatus()),
            uint(SimpleVotingSystem.WorkflowStatus.COMPLETED)
        );

        vm.stopPrank();
    }

    function testCannotAddCandidateAfterRegisterPhase() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );

        vm.expectRevert("Invalid workflow status for this action");
        votingSystem.addCandidate("Bob");
        vm.stopPrank();
    }

    // ============ Candidate Registration Tests ============

    function testAddMultipleCandidates() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        vm.stopPrank();

        assertEq(votingSystem.getCandidatesCount(), 3);

        SimpleVotingSystem.Candidate memory c1 = votingSystem.getCandidate(1);
        assertEq(c1.name, "Alice");

        SimpleVotingSystem.Candidate memory c2 = votingSystem.getCandidate(2);
        assertEq(c2.name, "Bob");
    }

    function testCannotAddEmptyCandidate() public {
        vm.prank(admin);
        vm.expectRevert("Candidate name cannot be empty");
        votingSystem.addCandidate("");
    }

    // ============ Funding Tests ============

    function testFounderCanFundCandidate() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        vm.stopPrank();

        vm.prank(founder1);
        votingSystem.fundCandidate{value: 2 ether}(1);

        assertEq(votingSystem.getCandidateFunds(1), 2 ether);
        assertEq(address(votingSystem).balance, 2 ether);
    }

    function testMultipleFoundersCanFund() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        vm.stopPrank();

        vm.prank(founder1);
        votingSystem.fundCandidate{value: 1 ether}(1);

        vm.prank(founder2);
        votingSystem.fundCandidate{value: 2 ether}(1);

        assertEq(votingSystem.getCandidateFunds(1), 3 ether);
    }

    function testCannotFundOutsideFoundPhase() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        vm.stopPrank();

        vm.prank(founder1);
        vm.expectRevert("Invalid workflow status for this action");
        votingSystem.fundCandidate{value: 1 ether}(1);
    }

    function testCannotFundWithZeroValue() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        vm.stopPrank();

        vm.prank(founder1);
        vm.expectRevert("Must send funds");
        votingSystem.fundCandidate(1);
    }

    // ============ Time-Based Voting Tests ============

    function testCannotVoteBeforeOneHour() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        vm.prank(voter1);
        vm.expectRevert("Voting not yet open");
        votingSystem.vote(1);
    }

    function testCanVoteAfterOneHour() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        // Warp time forward by 1 hour
        vm.warp(block.timestamp + 1 hours);

        vm.prank(voter1);
        votingSystem.vote(1);

        assertEq(votingSystem.getTotalVotes(1), 1);
    }

    // ============ NFT Integration Tests ============

    function testNFTMintedOnVote() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours);

        assertEq(voteNFT.balanceOf(voter1), 0);

        vm.prank(voter1);
        votingSystem.vote(1);

        assertEq(voteNFT.balanceOf(voter1), 1);
    }

    function testCannotVoteTwice() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours);

        vm.startPrank(voter1);
        votingSystem.vote(1);

        vm.expectRevert("You have already voted");
        votingSystem.vote(1);
        vm.stopPrank();
    }

    function testMultipleVotersCanVote() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours);

        vm.prank(voter1);
        votingSystem.vote(1);

        vm.prank(voter2);
        votingSystem.vote(2);

        vm.prank(voter3);
        votingSystem.vote(1);

        assertEq(votingSystem.getTotalVotes(1), 2);
        assertEq(votingSystem.getTotalVotes(2), 1);
        assertEq(voteNFT.totalSupply(), 3);
    }

    // ============ Winner Selection Tests ============

    function testCannotGetWinnerBeforeCompleted() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");

        vm.expectRevert("Invalid workflow status for this action");
        votingSystem.getWinner();
        vm.stopPrank();
    }

    function testGetWinnerInCompletedPhase() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours);

        // Vote
        vm.prank(voter1);
        votingSystem.vote(2);
        vm.prank(voter2);
        votingSystem.vote(2);
        vm.prank(voter3);
        votingSystem.vote(1);

        // Move to COMPLETED
        vm.prank(admin);
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.COMPLETED
        );

        SimpleVotingSystem.Candidate memory winner = votingSystem.getWinner();
        assertEq(winner.id, 2);
        assertEq(winner.name, "Bob");
        assertEq(winner.voteCount, 2);
    }

    function testWinnerWithTie() public {
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours);

        vm.prank(voter1);
        votingSystem.vote(1);
        vm.prank(voter2);
        votingSystem.vote(2);

        vm.prank(admin);
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.COMPLETED
        );

        // In case of tie, returns first candidate with max votes
        SimpleVotingSystem.Candidate memory winner = votingSystem.getWinner();
        assertEq(winner.voteCount, 1);
    }

    // ============ Integration Tests ============

    function testFullWorkflow() public {
        // 1. Register candidates
        vm.startPrank(admin);
        votingSystem.addCandidate("Alice");
        votingSystem.addCandidate("Bob");
        votingSystem.addCandidate("Charlie");
        assertEq(votingSystem.getCandidatesCount(), 3);

        // 2. Move to FOUND_CANDIDATES
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.FOUND_CANDIDATES
        );
        vm.stopPrank();

        // 3. Fund candidates
        vm.prank(founder1);
        votingSystem.fundCandidate{value: 1 ether}(1);
        vm.prank(founder2);
        votingSystem.fundCandidate{value: 2 ether}(2);

        assertEq(votingSystem.getCandidateFunds(1), 1 ether);
        assertEq(votingSystem.getCandidateFunds(2), 2 ether);

        // 4. Move to VOTE
        vm.prank(admin);
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.VOTE
        );

        // 5. Wait 1 hour and vote
        vm.warp(block.timestamp + 1 hours);

        vm.prank(voter1);
        votingSystem.vote(2);
        vm.prank(voter2);
        votingSystem.vote(2);
        vm.prank(voter3);
        votingSystem.vote(3);

        assertEq(votingSystem.getTotalVotes(1), 0);
        assertEq(votingSystem.getTotalVotes(2), 2);
        assertEq(votingSystem.getTotalVotes(3), 1);

        // 6. Move to COMPLETED and get winner
        vm.prank(admin);
        votingSystem.changeWorkflowStatus(
            SimpleVotingSystem.WorkflowStatus.COMPLETED
        );

        SimpleVotingSystem.Candidate memory winner = votingSystem.getWinner();
        assertEq(winner.id, 2);
        assertEq(winner.name, "Bob");
        assertEq(winner.voteCount, 2);
        assertEq(winner.fundsReceived, 2 ether);
    }
}
