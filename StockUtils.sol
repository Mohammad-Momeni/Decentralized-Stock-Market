// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Contracts ^5.0.0
pragma solidity ^0.8.20;
import "hardhat/console.sol";

library StockUtils {

    function print_sell_log(uint256 orderID, string memory symbol, address seller, uint256 payed_stock,
                            uint256 equivalent_ETH, uint256 created_time) public pure{

        console.log("\nThe order #", orderID);
        console.log("\nFor Stock: ", symbol);
        console.log("For wallet <", seller, "> ");
        console.log("With selling a balance of ", payed_stock);
        console.log("Worth of: ", equivalent_ETH, " WEI");
        console.log("LOG: Order creation: ", created_time,"\n\n");
    }

    function print_buy_log(uint256 orderID, string memory symbol, address buyer, uint256 payed_ETH,
                           uint256 equivalent_Stock, uint256 created_time) public pure{

        console.log("\nThe order #", orderID);
        console.log("\nFor Stock: ", symbol);
        console.log("For wallet <", buyer, "> ");
        console.log("With buying a balance of ", equivalent_Stock);
        console.log("Paying: ", payed_ETH, " WEI");
        console.log("LOG: Order creation: ", created_time,"\n\n");
    }

    function print_buy_completion(uint256 orderID, string memory symbol, address buyer, uint256 payed_ETH,
                                  uint256 equivalent_Stock, uint256 created_time) public pure{

        console.log("\n------------------COMPLETED:------------------- ");
        print_buy_log(orderID, symbol, buyer, payed_ETH, equivalent_Stock, created_time);
    }

    function print_sell_completion(uint256 orderID, string memory symbol, address seller, uint256 payed_stock,
                                    uint256 equivalent_ETH, uint256 created_time) public pure{

        console.log("\n------------------COMPLETED:------------------- ");
        print_sell_log(orderID, symbol, seller, payed_stock, equivalent_ETH, created_time);
    }
}
