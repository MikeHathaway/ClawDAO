// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {DAOFactory} from "../src/DAOFactory.sol";

/// @title DeployScript
/// @notice Deployment script for DAOFactory
/// @dev Usage:
///   # Set environment variables
///   export IDENTITY_REGISTRY="0x..."
///   export REPUTATION_REGISTRY="0x..."
///   export REQUIRE_AGENT_CALLER="true"  # or "false"
///   export PRIVATE_KEY="0x..."
///
///   # Deploy to testnet
///   forge script script/Deploy.s.sol:DeployScript --rpc-url $RPC_URL --broadcast
///
///   # Deploy to mainnet (add --verify for etherscan)
///   forge script script/Deploy.s.sol:DeployScript --rpc-url $RPC_URL --broadcast --verify
contract DeployScript is Script {
    function run() public {
        // Load configuration from environment
        address identityRegistry = vm.envAddress("IDENTITY_REGISTRY");
        address reputationRegistry = vm.envAddress("REPUTATION_REGISTRY");
        bool requireAgentCaller = vm.envBool("REQUIRE_AGENT_CALLER");

        console.log("Deploying DAOFactory...");
        console.log("Identity Registry:", identityRegistry);
        console.log("Reputation Registry:", reputationRegistry);
        console.log("Require Agent Caller:", requireAgentCaller);

        vm.startBroadcast();

        DAOFactory factory = new DAOFactory(
            identityRegistry,
            reputationRegistry,
            requireAgentCaller
        );

        vm.stopBroadcast();

        console.log("DAOFactory deployed at:", address(factory));
    }
}

/// @title CreateDAOScript
/// @notice Script to create a new DAO using an existing factory
/// @dev Usage:
///   export FACTORY_ADDRESS="0x..."
///   export DAO_NAME="My DAO"
///   export TOKEN_NAME="My Token"
///   export TOKEN_SYMBOL="MTK"
///   export CALLER_AGENT_ID="123"
///   export INITIAL_AGENT_IDS="1,2,3"
///   export INITIAL_WALLETS="0x...,0x...,0x..."
///   export INITIAL_AMOUNTS="100000,100000,100000"  # In ether units
///   export VOTING_DELAY="1"
///   export VOTING_PERIOD="50400"  # ~1 week on mainnet
///   export PROPOSAL_THRESHOLD="0"
///
///   forge script script/Deploy.s.sol:CreateDAOScript --rpc-url $RPC_URL --broadcast
contract CreateDAOScript is Script {
    function run() public {
        // Load factory
        address factoryAddress = vm.envAddress("FACTORY_ADDRESS");
        DAOFactory factory = DAOFactory(factoryAddress);

        // Load DAO parameters
        string memory daoName = vm.envString("DAO_NAME");
        string memory tokenName = vm.envString("TOKEN_NAME");
        string memory tokenSymbol = vm.envString("TOKEN_SYMBOL");
        uint256 callerAgentId = vm.envUint("CALLER_AGENT_ID");

        // Parse arrays (comma-separated)
        uint256[] memory agentIds = _parseUintArray(vm.envString("INITIAL_AGENT_IDS"));
        address[] memory wallets = _parseAddressArray(vm.envString("INITIAL_WALLETS"));
        uint256[] memory amounts = _parseUintArray(vm.envString("INITIAL_AMOUNTS"));

        // Convert amounts to wei
        for (uint256 i = 0; i < amounts.length; i++) {
            amounts[i] = amounts[i] * 1 ether;
        }

        uint48 votingDelay = uint48(vm.envUint("VOTING_DELAY"));
        uint32 votingPeriod = uint32(vm.envUint("VOTING_PERIOD"));
        uint256 proposalThreshold = vm.envUint("PROPOSAL_THRESHOLD");

        console.log("Creating DAO:", daoName);
        console.log("Token:", tokenName, tokenSymbol);
        console.log("Initial agents:", agentIds.length);

        DAOFactory.DAOParams memory params = DAOFactory.DAOParams({
            name: daoName,
            tokenName: tokenName,
            tokenSymbol: tokenSymbol,
            callerAgentId: callerAgentId,
            initialAgentIds: agentIds,
            initialWallets: wallets,
            initialTokenAmounts: amounts,
            votingDelay: votingDelay,
            votingPeriod: votingPeriod,
            proposalThreshold: proposalThreshold
        });

        vm.startBroadcast();

        DAOFactory.DAOAddresses memory addresses = factory.createDAO(params);

        vm.stopBroadcast();

        console.log("DAO created successfully!");
        console.log("DAOCore:", addresses.daoCore);
        console.log("Token:", addresses.token);
        console.log("TaskManager:", addresses.taskManager);
    }

    function _parseUintArray(string memory input) internal pure returns (uint256[] memory) {
        // Simple comma-separated parser
        bytes memory inputBytes = bytes(input);
        uint256 count = 1;
        for (uint256 i = 0; i < inputBytes.length; i++) {
            if (inputBytes[i] == ",") count++;
        }

        uint256[] memory result = new uint256[](count);
        uint256 idx = 0;
        uint256 start = 0;

        for (uint256 i = 0; i <= inputBytes.length; i++) {
            if (i == inputBytes.length || inputBytes[i] == ",") {
                bytes memory segment = new bytes(i - start);
                for (uint256 j = start; j < i; j++) {
                    segment[j - start] = inputBytes[j];
                }
                result[idx++] = _parseUint(string(segment));
                start = i + 1;
            }
        }

        return result;
    }

    function _parseAddressArray(string memory input) internal pure returns (address[] memory) {
        bytes memory inputBytes = bytes(input);
        uint256 count = 1;
        for (uint256 i = 0; i < inputBytes.length; i++) {
            if (inputBytes[i] == ",") count++;
        }

        address[] memory result = new address[](count);
        uint256 idx = 0;
        uint256 start = 0;

        for (uint256 i = 0; i <= inputBytes.length; i++) {
            if (i == inputBytes.length || inputBytes[i] == ",") {
                bytes memory segment = new bytes(i - start);
                for (uint256 j = start; j < i; j++) {
                    segment[j - start] = inputBytes[j];
                }
                result[idx++] = _parseAddress(string(segment));
                start = i + 1;
            }
        }

        return result;
    }

    function _parseUint(string memory s) internal pure returns (uint256) {
        bytes memory b = bytes(s);
        uint256 result = 0;
        for (uint256 i = 0; i < b.length; i++) {
            require(b[i] >= 0x30 && b[i] <= 0x39, "Invalid uint string");
            result = result * 10 + (uint8(b[i]) - 48);
        }
        return result;
    }

    function _parseAddress(string memory s) internal pure returns (address) {
        bytes memory b = bytes(s);
        require(b.length == 42, "Invalid address length");
        require(b[0] == "0" && b[1] == "x", "Address must start with 0x");

        uint160 result = 0;
        for (uint256 i = 2; i < 42; i++) {
            result *= 16;
            uint8 c = uint8(b[i]);
            if (c >= 48 && c <= 57) {
                result += c - 48;
            } else if (c >= 65 && c <= 70) {
                result += c - 55;
            } else if (c >= 97 && c <= 102) {
                result += c - 87;
            } else {
                revert("Invalid address character");
            }
        }
        return address(result);
    }
}
