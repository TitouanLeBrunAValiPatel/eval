// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "./VoteNFT.sol";

/**
 * @title SimpleVotingSystem
 * @dev Advanced voting system with role-based access control, workflow management, and NFT-based voting
 */
contract SimpleVotingSystem is AccessControl {
    // Role definitions
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant FOUNDER_ROLE = keccak256("FOUNDER_ROLE");

    // Workflow status enum
    enum WorkflowStatus {
        REGISTER_CANDIDATES,
        FOUND_CANDIDATES,
        VOTE,
        COMPLETED
    }

    struct Candidate {
        uint id;
        string name;
        uint voteCount;
        uint fundsReceived;
    }

    WorkflowStatus public workflowStatus;
    uint256 public voteStartTime;
    VoteNFT public voteNFT;

    mapping(uint => Candidate) public candidates;
    uint[] private candidateIds;

    // Events
    event CandidateAdded(uint indexed candidateId, string name);
    event WorkflowStatusChanged(
        WorkflowStatus oldStatus,
        WorkflowStatus newStatus
    );
    event CandidateFunded(
        uint indexed candidateId,
        address indexed founder,
        uint amount
    );
    event Voted(address indexed voter, uint indexed candidateId, uint tokenId);
    event WinnerDeclared(uint indexed candidateId, string name, uint voteCount);

    modifier onlyInStatus(WorkflowStatus _status) {
        require(
            workflowStatus == _status,
            "Invalid workflow status for this action"
        );
        _;
    }

    /**
     * @dev Constructor initializes the contract with VoteNFT address
     * @param _voteNFTAddress Address of the VoteNFT contract
     */
    constructor(address _voteNFTAddress) {
        require(_voteNFTAddress != address(0), "Invalid VoteNFT address");

        voteNFT = VoteNFT(_voteNFTAddress);
        workflowStatus = WorkflowStatus.REGISTER_CANDIDATES;

        // Grant admin role to deployer
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
    }

    /**
     * @dev Adds a new candidate (only admin in REGISTER_CANDIDATES phase)
     * @param _name Name of the candidate
     */
    function addCandidate(
        string memory _name
    )
        public
        onlyRole(ADMIN_ROLE)
        onlyInStatus(WorkflowStatus.REGISTER_CANDIDATES)
    {
        require(bytes(_name).length > 0, "Candidate name cannot be empty");
        uint candidateId = candidateIds.length + 1;
        candidates[candidateId] = Candidate(candidateId, _name, 0, 0);
        candidateIds.push(candidateId);

        emit CandidateAdded(candidateId, _name);
    }

    /**
     * @dev Changes workflow status (only admin)
     * @param _newStatus New workflow status
     */
    function changeWorkflowStatus(
        WorkflowStatus _newStatus
    ) public onlyRole(ADMIN_ROLE) {
        require(_newStatus != workflowStatus, "Already in this status");
        require(
            uint(_newStatus) == uint(workflowStatus) + 1,
            "Cannot skip workflow phases"
        );

        WorkflowStatus oldStatus = workflowStatus;
        workflowStatus = _newStatus;

        // Set vote start time when entering VOTE phase
        if (_newStatus == WorkflowStatus.VOTE) {
            voteStartTime = block.timestamp;
        }

        emit WorkflowStatusChanged(oldStatus, _newStatus);
    }

    /**
     * @dev Allows founders to fund candidates (only in FOUND_CANDIDATES phase)
     * @param _candidateId ID of the candidate to fund
     */
    function fundCandidate(
        uint _candidateId
    )
        public
        payable
        onlyRole(FOUNDER_ROLE)
        onlyInStatus(WorkflowStatus.FOUND_CANDIDATES)
    {
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );
        require(msg.value > 0, "Must send funds");

        candidates[_candidateId].fundsReceived += msg.value;

        emit CandidateFunded(_candidateId, msg.sender, msg.value);
    }

    /**
     * @dev Vote for a candidate (only in VOTE phase, after 1 hour delay, without NFT)
     * @param _candidateId ID of the candidate to vote for
     */
    function vote(uint _candidateId) public onlyInStatus(WorkflowStatus.VOTE) {
        require(
            block.timestamp >= voteStartTime + 1 hours,
            "Voting not yet open"
        );
        require(voteNFT.balanceOf(msg.sender) == 0, "You have already voted");
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );

        // Mint NFT to voter
        uint256 tokenId = voteNFT.mint(msg.sender);

        // Increment vote count
        candidates[_candidateId].voteCount += 1;

        emit Voted(msg.sender, _candidateId, tokenId);
    }

    /**
     * @dev Gets the winner of the vote (only in COMPLETED phase)
     * @return Candidate memory The winning candidate
     */
    function getWinner()
        public
        onlyInStatus(WorkflowStatus.COMPLETED)
        returns (Candidate memory)
    {
        require(candidateIds.length > 0, "No candidates registered");

        uint winningCandidateId = 1;
        uint highestVoteCount = candidates[1].voteCount;

        for (uint i = 2; i <= candidateIds.length; i++) {
            if (candidates[i].voteCount > highestVoteCount) {
                highestVoteCount = candidates[i].voteCount;
                winningCandidateId = i;
            }
        }

        Candidate memory winner = candidates[winningCandidateId];
        emit WinnerDeclared(winner.id, winner.name, winner.voteCount);

        return winner;
    }

    /**
     * @dev Gets total votes for a candidate
     * @param _candidateId ID of the candidate
     * @return uint Vote count
     */
    function getTotalVotes(uint _candidateId) public view returns (uint) {
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );
        return candidates[_candidateId].voteCount;
    }

    /**
     * @dev Gets the number of registered candidates
     * @return uint Number of candidates
     */
    function getCandidatesCount() public view returns (uint) {
        return candidateIds.length;
    }

    /**
     * @dev Gets candidate details by ID
     * @param _candidateId ID of the candidate
     * @return Candidate memory Candidate details
     */
    function getCandidate(
        uint _candidateId
    ) public view returns (Candidate memory) {
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );
        return candidates[_candidateId];
    }

    /**
     * @dev Gets funds received by a candidate
     * @param _candidateId ID of the candidate
     * @return uint Funds received
     */
    function getCandidateFunds(uint _candidateId) public view returns (uint) {
        require(
            _candidateId > 0 && _candidateId <= candidateIds.length,
            "Invalid candidate ID"
        );
        return candidates[_candidateId].fundsReceived;
    }
}
