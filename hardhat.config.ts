import { defineConfig } from "hardhat/config";

/**
 * Hardhat configuration for RebelThrone contracts
 *
 * Compiler settings used for mainnet deployment:
 * - Solidity: 0.8.33
 * - EVM Version: osaka
 * - Optimizer: enabled, 200 runs
 */
export default defineConfig({
  solidity: {
    profiles: {
      default: {
        version: "0.8.33",
        settings: {
          evmVersion: "osaka",
          optimizer: {
            enabled: true,
            runs: 200,
          },
        },
      },
    },
  },
});
