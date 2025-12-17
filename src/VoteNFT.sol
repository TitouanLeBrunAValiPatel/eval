// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title VoteNFT
 * @dev Simple NFT contract that mints one token per voter
 * Only the voting contract can mint tokens
 */
contract VoteNFT is ERC721, Ownable {
    uint256 private _tokenIdCounter;

    constructor() ERC721("Vote Token", "VOTE") Ownable(msg.sender) {}

    /**
     * @dev Mints a new vote NFT to the voter
     * @param to Address of the voter
     * @return tokenId The ID of the minted token
     */
    function mint(address to) external onlyOwner returns (uint256) {
        _tokenIdCounter++;
        uint256 tokenId = _tokenIdCounter;
        _safeMint(to, tokenId);
        return tokenId;
    }

    /**
     * @dev Returns the total number of tokens minted
     */
    function totalSupply() external view returns (uint256) {
        return _tokenIdCounter;
    }
}
