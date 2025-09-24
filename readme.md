# Decentralized Stock Market Project

This repository contains a final project for a **Foundations of Cryptocurrencies** course, which is a decentralized stock market implemented using **Solidity** smart contracts. The main objective is to provide a practical introduction to smart contract development and key blockchain concepts, including access control, on-chain data structures, and integration with external data sources using oracles.

The project is designed to offer hands-on experience in building a secure and functional decentralized application. More detailed information, including the specific requirements and a breakdown of the project's sections, can be found in the accompanying PDF document.

You can view the deployed contract [Here](https://sepolia.etherscan.io/address/0x744383aF0792F7370265B94829387dBBBDF1d828)

-----

## 📂 File Structure

```
.
├── contracts/
│   ├── StockMarket.sol
│   └── StockUtils.sol
└── tests/
    └── Tests.sol
```

  * **`StockMarket.sol`**: The core smart contract for the stock market. It handles the main logic for stock registration, price updates, and trade execution. It uses libraries for security and utility, and integrates with Chainlink to fetch real-world data.
  * **`StockUtils.sol`**: A utility library that contains helper functions to be used by the main contract, such as logging and data manipulation.
  * **`Tests.sol`**: A test suite written in Solidity to verify the correct functionality of the `StockMarket.sol` contract.

-----

## 💻 Objective and Features

The overall objective of this project is to create a functional, decentralized stock market on a blockchain. The implementation demonstrates several key features of blockchain development:

  * **Smart Contract Development**: The project is built with Solidity, focusing on best practices for designing and implementing secure, robust contracts.
  * **Access Control**: The contracts use access control mechanisms, specifically the `Ownable` pattern from OpenZeppelin, to ensure that only authorized users (the contract owner) can perform sensitive actions like adding or deleting stocks.
  * **External Data Integration**: The system utilizes **Chainlink Oracles** to connect the on-chain application with real-world stock prices. This addresses the challenge of getting external data onto the blockchain in a secure and reliable manner.
  * **Data Structures**: The project employs various Solidity data structures, such as `mapping` and `struct`, to efficiently manage stock information, user data, and trade orders.
  * **Testing and Deployment**: The project includes a dedicated test file (`Tests.sol`) to ensure the contracts behave as expected. The final project is designed to be deployed on a test network (e.g., Sepolia or Mumbai).

-----

## 🚀 Getting Started

To get started with this project, you will need a development environment for smart contracts, such as **Hardhat** or **Truffle**, along with the necessary dependencies.

1.  **Clone the repository**.
2.  **Install dependencies**: Install the required libraries, including OpenZeppelin and Chainlink contracts.
3.  **Compile the contracts**: Use your development environment to compile the `.sol` files.
4.  **Run the tests**: Execute the tests to verify the contract's functionality.
5.  **Deploy to a testnet**: Follow the instructions in the PDF to deploy the `StockMarket.sol` contract to a test network.