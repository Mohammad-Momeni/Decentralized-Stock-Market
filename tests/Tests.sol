// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;
import "../StockMarket.sol"; 
import "remix_tests.sol";
import "remix_accounts.sol";

contract TestStockMarket {
    
    StockMarket stockMarket;
    address owner = TestsAccounts.getAccount(0);
    address user1 = TestsAccounts.getAccount(1);
    
    function beforeEach() public {
        
        stockMarket = new StockMarket();
    }

    function OwnerAddStock() public {
        stockMarket.registerStock("I.B.M.", "IBM");
        
        Assert.equal(stockMarket.StockSymbolToName("IBM"), "I.B.M.", "Stock name should be IBM");
        Assert.ok(stockMarket.StockSymbols("IBM"), "Stock should be listed");
    }

    function AddStock() public {
        stockMarket.registerStock("Nvidia", "NVID");

        Stock token = Stock(stockMarket.stockContracts("NVID"));
        Assert.equal(token.name(), "Nvidia", "Token name should be 'Nvidia'");
        Assert.equal(token.symbol(), "NVID", "Token symbol should be 'NVID'");
    }

    function PriceUpdate() public {
        stockMarket.registerStock("Samsung", "SMSNG");
        uint256 simulatedPrice = 200;
        stockMarket.manualUpdatePrice("SMSNG", simulatedPrice);

        Assert.equal(stockMarket.latestPrice("SMSNG"), simulatedPrice, "The price is false.");
        Assert.notEqual(stockMarket.lastUpdated("SMSNG"), 0, "The lastUpdated timestamp should not be zero.");
    }

    function MintAndBurnFunctions() public {
        stockMarket.registerStock("Amazon", "AMZN");
        
        stockMarket.mintStock("AMZN", user1, 1000);
        Stock amzn = Stock(stockMarket.stockContracts("AMZN"));
        Assert.equal(amzn.balanceOf(user1), 1000, "User should receive minted tokens");
        
        stockMarket.burnStock("AMZN", user1, 500);
        Assert.equal(amzn.balanceOf(user1), 500, "User balance should decrease after burn");
    }

    function StockDeletion() public {
        stockMarket.registerStock("Meta", "META");
        
        stockMarket.deleteStock("Meta", "META");
        
        Assert.ok(!stockMarket.stockSymbolContains("META"), "Stock should be unregistered");
        Assert.ok(true, "Check logs for stockDeletion event");
    }
}