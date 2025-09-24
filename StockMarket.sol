// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Contracts ^5.0.0
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@chainlink/contracts/src/v0.8/ChainlinkClient.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./StockUtils.sol";
using StockUtils for uint256;


contract Stock is ERC20, ERC20Burnable, Ownable {

    constructor(string memory name, string memory symbol)
        ERC20(name, symbol)
        Ownable(msg.sender){
    }

    function decimals() public view virtual override returns (uint8) {
        return 12;
    }

    function burn(address account, uint256 amount) public onlyOwner {
        _burn(account, amount);
    }

    function mint(address account, uint256 amount) public onlyOwner {
        _mint(account, amount);
    }
}


contract StockMarket is Ownable, ChainlinkClient{

    using Chainlink for Chainlink.Request;

    address private initial_owner;
    mapping(string => Stock) public stockContracts;
    event buyStock (string symbol, address sender, uint256 _amount);
    event sellStock (string symbol, address sender, uint256 _amount);
    event stockCreation (string name, address sender);
    event stockDeletion (string name, address sender);
    event requestID(string label, string value);
    event FulfillCalled(bytes32 requestId, address caller, uint256 price);

    mapping(bytes32 => string) public requestSymbol;
    mapping(string => uint256) public latestPrice;
    mapping(string => uint256) public lastUpdated;
    uint256 order_counter = 0;
    uint256 public priceValidationTime;
    address private oracle;
    bytes32 private jobId;
    uint256 private fee;

    struct BUY {
        string symbol;
        uint256 orderID;
        address buyer;
        uint256 payed_ETH;
        uint256 price;
        uint256 equivalent_Stock;
        uint256 created_time;
        uint256 finished_time;
        uint256 remained_Stock;  // will go from equivalent_Stock to 0 when finished
        bool is_done;
    }
    struct SELL {
        string symbol;
        uint256 orderID;
        address seller;
        uint256 payed_Stock;
        uint256 price;
        uint256 equivalent_ETH;
        uint256 created_time;
        uint256 finished_time;
        uint256 remained_Stock;  // will go from payed_Stock to 0 when finished
        bool is_done;
    }

    mapping (string => bool) public StockSymbols;
    mapping (string => string) public StockSymbolToName;
    mapping (string => uint256) public StockOffers;
    mapping (string => uint256) public StockRequests;
    mapping (string => BUY[]) public StockBuyList;
    mapping (string => SELL[]) public StockSellList;
    

    constructor() Ownable(msg.sender) {
        initial_owner = msg.sender;
        _setChainlinkToken(0x779877A7B0D9E8603169DdbD7836e478b4624789);
        _setChainlinkOracle(0x6090149792dAAeE9D1D568c9f9a6F6B46AA29eFD);
        oracle = 0x6090149792dAAeE9D1D568c9f9a6F6B46AA29eFD;
        jobId = 0xca98366cc7314957b8c012c72f05aeeb00000000000000000000000000000000;
        priceValidationTime = 180;
        fee = 0.1 * 10 ** 18;
    }

    function setupChainlink(bytes32 _jobId, uint256 _fee) public onlyOwner {
        jobId = _jobId;
        fee = _fee;
    }

    function stockSymbolContains(string memory symbol) public view returns (bool){
        return StockSymbols[symbol];
    }

    modifier onlyMarket(){
        require((msg.sender == address(this)), "Only the market is allowed");
        _;
    }

    modifier registeredStock(string memory symbol){
        require((stockSymbolContains(symbol) == true), "The desired stock is not registered.");
        _;
    }

    modifier unregisteredStock(string memory symbol){
        require((!stockSymbolContains(symbol)), "The desired stock is already registered.");
        _;
    }

    function registerStock(string memory name, string memory symbol) public unregisteredStock(symbol) onlyOwner{
    
        Stock newStock = new Stock(name, symbol);
        stockContracts[symbol] = newStock;
        StockSymbols[symbol] = true;
        StockSymbolToName[symbol] = name;
        StockOffers[symbol] = 0;
        StockRequests[symbol] = 0;

        emit stockCreation(name, msg.sender);

    }

    function deleteStock(string memory name, string memory symbol) public onlyOwner registeredStock(symbol) onlyOwner{
        
        delete StockSymbolToName[symbol];
        delete StockOffers[symbol];
        delete StockRequests[symbol];
        delete stockContracts[symbol];
        StockSymbols[symbol] = false;
        emit stockDeletion(name, msg.sender);
    }

    function setPriceValidationTime(uint256 _seconds) public onlyOwner {
        priceValidationTime = _seconds;
    }

    event PriceUpdated(string symbol, uint256 price, uint256 timestamp);


    function requestPriceUpdate(string memory symbol) public onlyOwner returns (bytes32 requestId) {

        uint256 linkBalance = LinkTokenInterface(_chainlinkTokenAddress()).balanceOf(address(this));
        require(linkBalance >= fee, "Not enough LINK to pay fee.");
        string memory url = string(abi.encodePacked(
            "https://www.alphavantage.co/query?function=GLOBAL_QUOTE&symbol=",
            symbol,
            "&apikey=8A1FSA2IKOVEN48Z"
            )
        );

        Chainlink.Request memory req = _buildChainlinkRequest(jobId, address(this), this.fulfill.selector);
        req._add("get", url);
        req._add("path", "Global Quote,05. price");
        req._addInt("times", 1e3);

        requestId = _sendChainlinkRequestTo(oracle, req, fee);
        requestSymbol[requestId] = symbol;
        emit requestID("Request ID sent", bytes32ToString(requestId));
        return requestId;

    }

    function fulfill(bytes32 requestId, uint256 price) public recordChainlinkFulfillment(requestId) {
        emit FulfillCalled(requestId, msg.sender, price);

        string memory symbol = requestSymbol[requestId];
        latestPrice[symbol] = price;
        lastUpdated[symbol] = block.timestamp;

        emit PriceUpdated(symbol, price, block.timestamp);
    }

    function bytes32ToString(bytes32 bytesID) public pure returns (string memory) {
        uint8 i = 0;
        while (i < 32 && bytesID[i] != 0) {
            i++;
        }
        bytes memory bytesArray = new bytes(i);
        for (i = 0; i < 32 && bytesID[i] != 0; i++) {
            bytesArray[i] = bytesID[i];
        }
        return string(bytesArray);
    }

    function token_balance(string memory symbol) public onlyOwner registeredStock(symbol) view returns (uint256){

        return stockContracts[symbol].balanceOf(address(this));
    }

    function user_stock_balance(string memory symbol) public registeredStock(symbol) view returns (uint256){

        return stockContracts[symbol].balanceOf(address(msg.sender));
    }

    function approveForTransfer(address spender, uint256 amount, string memory symbol) public{

        stockContracts[symbol].approve(spender, amount);
    }

    function transferStock(address sender, address receiver, uint256 amount, string memory symbol) public {

        stockContracts[symbol].transferFrom(sender, receiver, amount);
    }

    function Buy(string memory symbol) public registeredStock(symbol) payable{

        require(msg.value <= address(msg.sender).balance, "Insufficient ETH amount");
        Stock stock = stockContracts[symbol];
        require(block.timestamp - lastUpdated[symbol] <= priceValidationTime, "Price is expired.");

        SELL[] memory stock_sell_list = StockSellList[symbol];
        uint256 price = latestPrice[symbol];
 
        uint256 tokensToBuy = WEItoStock(price, msg.value);

        BUY memory order = BUY(symbol, order_counter++, msg.sender, msg.value, price, 
                               tokensToBuy, block.timestamp, 0, tokensToBuy, false);
        
        if (stock_sell_list.length == 0 || stock_sell_list[stock_sell_list.length-1].is_done){
            StockUtils.print_buy_log(order.orderID, order.symbol, order.buyer, order.payed_ETH, 
                                     order.equivalent_Stock, order.created_time);
            StockBuyList[symbol].push(order);
            StockRequests[symbol] += order.remained_Stock;
        }
        else if (tokensToBuy > StockOffers[symbol]){
            
            StockUtils.print_buy_log(order.orderID, order.symbol, order.buyer, order.payed_ETH, 
                                     order.equivalent_Stock, order.created_time);
            StockRequests[symbol] += order.remained_Stock;
            order.remained_Stock = this._match_buy(symbol, order, stock_sell_list);
            StockBuyList[symbol].push(order);
        }
        else {
            StockRequests[symbol] += order.remained_Stock;
            order.remained_Stock = this._match_buy(symbol, order, stock_sell_list);
        }

        emit buyStock(symbol, msg.sender, msg.value);

    }

    function _match_buy(string memory symbol, BUY memory order, SELL[] memory stock_sell_list) public onlyMarket payable returns (uint256){

        Stock stock = stockContracts[symbol];

        for(uint256 i=0; i<stock_sell_list.length; i++){

            if (stock_sell_list[i].is_done){
                continue;
            }

            if (stock_sell_list[i].remained_Stock > order.remained_Stock){

                stock.transfer(order.buyer, order.remained_Stock);
                uint256 price = latestPrice[symbol];
                (bool sent, bytes memory data) = payable(stock_sell_list[i].seller).call{value: StocktoWEI(price, 
                                                                                                           order.remained_Stock)}("");
                require(sent, "Failed to send Ether");
                stock_sell_list[i].remained_Stock -= order.remained_Stock;

                StockOffers[symbol] -= order.remained_Stock;
                StockRequests[symbol] -= order.remained_Stock;    

                StockUtils.print_buy_completion(order.orderID, order.symbol, order.buyer, order.payed_ETH, 
                                                order.equivalent_Stock, order.created_time);
                return 0;
            }
            else if (stock_sell_list[i].remained_Stock == order.remained_Stock){
                stock.transfer(order.buyer, order.remained_Stock);
                uint256 price = latestPrice[symbol];
                (bool sent, bytes memory data) = payable(stock_sell_list[i].seller).call{value: StocktoWEI(price,
                                                                                                            order.remained_Stock)}("");
                require(sent, "Failed to send Ether");
                
                StockRequests[symbol] -= order.remained_Stock;
                StockOffers[symbol] -= order.remained_Stock;
                stock_sell_list[i].is_done = true;
                StockUtils.print_sell_completion(stock_sell_list[i].orderID, stock_sell_list[i].symbol,
                                                 stock_sell_list[i].seller, stock_sell_list[i].payed_Stock, 
                                                 stock_sell_list[i].equivalent_ETH, stock_sell_list[i].created_time);
                StockUtils.print_buy_completion(order.orderID, order.symbol, order.buyer, order.payed_ETH, 
                                                order.equivalent_Stock, order.created_time);
                
                return 0;
            }
            else { // if(sell_list[i].remained_Stock < order.remained_Stock)
                stock.transfer(order.buyer, stock_sell_list[i].remained_Stock);
                uint256 price = latestPrice[symbol];
                (bool sent, bytes memory data) = payable(stock_sell_list[i].seller).call{value: StocktoWEI(price,
                                                                                                            stock_sell_list[i].remained_Stock)}("");
                require(sent, "Failed to send Ether");
                
                StockOffers[symbol] -= stock_sell_list[i].remained_Stock;
                order.remained_Stock -= stock_sell_list[i].remained_Stock;
                StockRequests[symbol] -= stock_sell_list[i].remained_Stock;
                stock_sell_list[i].is_done = true;
                StockUtils.print_sell_completion(stock_sell_list[i].orderID, stock_sell_list[i].symbol,
                                                 stock_sell_list[i].seller, stock_sell_list[i].payed_Stock, 
                                                 stock_sell_list[i].equivalent_ETH, stock_sell_list[i].created_time);
                
            }
            

            if (order.remained_Stock == 0){  // the order is filled

                StockUtils.print_buy_completion(order.orderID, order.symbol, order.buyer, order.payed_ETH, 
                                                order.equivalent_Stock, order.created_time);
                return 0;
            }
        }
        return order.remained_Stock;
    }

    function Sell(string memory symbol, uint256 amount) public payable{

        Stock stock = stockContracts[symbol];
        BUY[] memory stock_buy_list = StockBuyList[symbol];

        require(stock.balanceOf(msg.sender) >= amount, "Insufficient Stock amount");        
        require(stock.allowance(msg.sender, address(this)) >= amount, "Market contract not approved to transfer tokens");

        uint256 price = latestPrice[symbol];
        uint256 ETHtoGet = StocktoWEI(price, amount);
        SELL memory order = SELL(symbol, order_counter++, msg.sender, amount, price, 
                                 ETHtoGet, block.timestamp, 0, amount, false);

        stock.transferFrom(order.seller, address(this), amount);

        if (stock_buy_list.length == 0 || stock_buy_list[stock_buy_list.length-1].is_done){
            StockUtils.print_sell_log(order.orderID, order.symbol,
                                      order.seller, order.payed_Stock, 
                                      order.equivalent_ETH, order.created_time);            
            StockSellList[symbol].push(order);
            StockOffers[symbol] += order.remained_Stock;
        }
        else if (amount > StockRequests[symbol]){
            StockUtils.print_sell_log(order.orderID, order.symbol,
                                      order.seller, order.payed_Stock, 
                                      order.equivalent_ETH, order.created_time);
            StockOffers[symbol] += order.remained_Stock;
            order.remained_Stock = this._match_sell(symbol, order, stock_buy_list);

            StockSellList[symbol].push(order);
        }
        else {
            StockOffers[symbol] += order.remained_Stock;
            order.remained_Stock = this._match_sell(symbol, order, stock_buy_list);
        }

        emit sellStock(symbol, msg.sender, msg.value);

    }


    function _match_sell(string memory symbol, SELL memory order, BUY[] memory stock_buy_list) public onlyMarket payable returns (uint256){

        Stock stock = stockContracts[symbol];

        for(uint256 i=0; i<stock_buy_list.length; i++){

            if (stock_buy_list[i].is_done){
                continue;
            }

            if (stock_buy_list[i].remained_Stock > order.remained_Stock){
                stock.transfer(stock_buy_list[i].buyer, order.remained_Stock);
                uint256 price = latestPrice[symbol];
                (bool sent, bytes memory data) = payable(order.seller).call{value: StocktoWEI(price, order.remained_Stock)}("");
                require(sent, "Failed to send Ether");                
                
                stock_buy_list[i].remained_Stock -= order.remained_Stock;
                StockOffers[symbol] -= order.remained_Stock;
                StockRequests[symbol] -= order.remained_Stock;
                order.finished_time = block.timestamp;
                StockUtils.print_sell_completion(order.orderID, order.symbol,
                                                 order.seller, order.payed_Stock, 
                                                 order.equivalent_ETH, order.created_time);
                return 0;
            }
            else if (stock_buy_list[i].remained_Stock == order.remained_Stock){
                stock.transfer(stock_buy_list[i].buyer, order.remained_Stock);
                uint256 price = latestPrice[symbol];
                (bool sent, bytes memory data) = payable(order.seller).call{value: StocktoWEI(price, order.remained_Stock)}("");
                require(sent, "Failed to send Ether");                
                
                StockRequests[symbol] -= order.remained_Stock;
                StockOffers[symbol] -= order.remained_Stock;
                order.finished_time = block.timestamp;
                stock_buy_list[i].finished_time = block.timestamp;
                stock_buy_list[i].is_done = true;
                StockUtils.print_buy_completion(stock_buy_list[i].orderID, stock_buy_list[i].symbol, 
                                                stock_buy_list[i].buyer, stock_buy_list[i].payed_ETH, 
                                                stock_buy_list[i].equivalent_Stock, stock_buy_list[i].created_time);
                StockUtils.print_sell_completion(order.orderID, order.symbol,
                                                 order.seller, order.payed_Stock, 
                                                 order.equivalent_ETH, order.created_time);
                            
                
                return 0;
            }
            else { 
                stock.transfer(stock_buy_list[i].buyer, stock_buy_list[i].remained_Stock);
                uint256 price = latestPrice[symbol];
                (bool sent, bytes memory data) = payable(order.seller).call{value: StocktoWEI(price, stock_buy_list[i].remained_Stock)}("");
                require(sent, "Failed to send Ether");               
                StockOffers[symbol] -= stock_buy_list[i].remained_Stock;                
                StockRequests[symbol] -= stock_buy_list[i].remained_Stock;
                order.remained_Stock -= stock_buy_list[i].remained_Stock;
                stock_buy_list[i].finished_time = block.timestamp;
                stock_buy_list[i].is_done = true;
                StockUtils.print_buy_completion(stock_buy_list[i].orderID, stock_buy_list[i].symbol, 
                                                stock_buy_list[i].buyer, stock_buy_list[i].payed_ETH, 
                                                stock_buy_list[i].equivalent_Stock, stock_buy_list[i].created_time);
                
                
            }
            

            if (order.remained_Stock == 0){  // the order is filled
                StockUtils.print_sell_completion(order.orderID, order.symbol,
                                                 order.seller, order.payed_Stock, 
                                                 order.equivalent_ETH, order.created_time);
                return 0;
            }
        }
        return order.remained_Stock;
    }

    function manualUpdatePrice(string memory symbol, uint256 price) public registeredStock(symbol) onlyOwner {
        latestPrice[symbol] = price;
        lastUpdated[symbol] = block.timestamp;
    }

    function mintStock(string memory symbol, address receiver, uint256 amount) public onlyOwner {

        stockContracts[symbol].mint(receiver, amount);
    }

    function burnStock(string memory symbol, address receiver, uint256 amount) public onlyOwner {

        stockContracts[symbol].burn(receiver, amount);
    }


    function StocktoWEI(uint256 price, uint256 amount) public pure returns (uint256) {

        return price * (10 ** 2) * amount;
    }

    function WEItoStock(uint256 price, uint256 amount) public pure returns (uint256) {

        return amount / (price * (10 ** 2));
    }

}
