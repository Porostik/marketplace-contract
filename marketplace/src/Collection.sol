// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.24;

import {ERC721, ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract Collection is ERC721URIStorage, Ownable {
    uint256 public nextTokenId = 0;

    constructor(address initOwner, string memory name_, string memory shortName_) ERC721(name_, shortName_) Ownable(initOwner) {}   

    function mintTo(address to, string calldata uri) internal onlyOwner returns (uint256 tokenId) {
        uint256 _tokenId = nextTokenId;
        _safeMint(to, _tokenId);
        _setTokenURI(tokenId, uri);
        nextTokenId++;
        tokenId;
    }

    function batchMint(address to, string[] calldata uris) external onlyOwner {
        for(uint256 i = 0; i < uris.length; i++) {
            mintTo(to, uris[i]);
        }
    }
}
