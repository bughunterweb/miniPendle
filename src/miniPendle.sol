// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./PTtoken.sol";
import "./YTtoken.sol";


contract MiniPendle {

    PTtoken public PT_token;

    YTtoken public YT_token;
    address public owner;
    uint256 public apy; // annual yield %
    uint256 public GlobalIndex;
    

    struct DepositInfo {
        uint256 amount;      // how many Eth was deposited
        uint256 timestamp ;   // deposit time used to see if a year has been passed
        address tokenreceive; // which token user got yeildToken or principalToken 
        uint256 userIndex;
    }
    

    mapping(address => mapping(uint256 => DepositInfo)) public deposits;


// we will keep `apy` constant for simplicity

    constructor(uint256 _apy) {
        apy = _apy;
        GlobalIndex = 1e18; // for simplicity
        PT_token = new PTtoken("PT stETH", "PT");
        YT_token = new YTtoken("YT stETH", "YT");
        owner = msg.sender; 
    }
     

  

    

   // deposit ETH (equivalent to stEth)
   // @param Token= which token you want in return Pt token or yeild Token
   
   function deposit (address Token) external payable {
 
    require(Token == address(PT_token) || Token == address(YT_token), "Invalid token");  
 
    uint HowMuchUserWillRecieve;
    uint returnAmount;
    address tokenreceives = address(YT_token);
    uint YeildPartof1Steth =(1 ether * apy) / (100 * 1e18) ; // here think like 10 dollar * 5 / 100 = 5% of 10 dollar


   if(Token == address(PT_token)) {

   uint perPtTokenPrice = 1 ether - YeildPartof1Steth;  // so now per PT token is worth (1 Eth - YeildPartof1Steth)

//Intention is to give only whole-number PT tokens, like 1 PT, 2 PT, 5 PT scaled by 1e18

    HowMuchUserWillRecieve = (msg.value / perPtTokenPrice) *1e18;  
   
    if (HowMuchUserWillRecieve == 0) revert("Deposit too small");

   PTtoken(address(PT_token)).mint(msg.sender,HowMuchUserWillRecieve); 
  
   returnAmount =msg.value - ((perPtTokenPrice * HowMuchUserWillRecieve)/1e18); 
   tokenreceives = address(PT_token);
   }  

  
   else {
 
 // here user will only get whole Yt token like 1,2 not 1.2 scaled to 1e18

   HowMuchUserWillRecieve = (msg.value / YeildPartof1Steth)*1e18; 
 
  if (HowMuchUserWillRecieve == 0) revert("Deposit too small");

   YTtoken(address(YT_token)).mint(msg.sender,HowMuchUserWillRecieve); // user will receive yt token.
 
  // YeildPartof1Steth * HowMuchUserWillRecieve --> this much amount user used here and send him the left of the amount if >0

  returnAmount = msg.value - (YeildPartof1Steth * HowMuchUserWillRecieve)/1e18;

     }


 // multiple deposit in same block will make user accounting wrong so keep that in mind it will be a loss for user not protocol 
uint256 id = uint256(keccak256(abi.encodePacked(msg.sender, block.timestamp))); // this should be emitted 

  deposits[msg.sender][id] = DepositInfo({
            amount: HowMuchUserWillRecieve,
            timestamp: block.timestamp,
            tokenreceive:tokenreceives,
             userIndex: GlobalIndex
        });
 
   // gas limit is to 2300 if msg.sender is a contract that needs more gas in receive()/fallback(), this may fail.
  if(returnAmount>0) payable(msg.sender).transfer(returnAmount);
   
   
  

} 


  function withdraw (uint256 id) public {

   
   DepositInfo memory UserDepositInfo = deposits[msg.sender][id];
  
    require(UserDepositInfo.amount >0 , "invalid withdraw");      

    delete deposits[msg.sender][id];
    
       uint HowMuchUserWillRecieve;
       uint returnAmount;
       address Token = UserDepositInfo.tokenreceive;


     if(Token == address(PT_token)) {

   // don't worry about manupilation of UserDepositInfo.timestamp, it can't happen due to above check UserDepositInfo.amount >0
     require(UserDepositInfo.timestamp + 365 days <= block.timestamp); // can't get token before 1 year
 
     PTtoken(address(PT_token)).burn(msg.sender,UserDepositInfo.amount);

   // user will receive this many ETH in return but during deposit for 1 ETh users paid only [1 ether - YeildPartof1Steth]
     HowMuchUserWillRecieve = UserDepositInfo.amount;     

   }

   else {
// can't get yeild after 1 year because if 1 pt Is gone in a year so 1 steth is gone , so how protcol will generate yeild and give to user
   
// here withdraw period is of 2 week , yes i am aware if user withdraws a week before, protocol will made profit
  
  require(block.timestamp >= UserDepositInfo.timestamp + 351 days && block.timestamp <= UserDepositInfo.timestamp + 365 days); 

  YTtoken(address(YT_token)).burn(msg.sender,UserDepositInfo.amount); // user will receive yt token.
 
   
 uint Earnedin1Year = (GlobalIndex * 1e18) / UserDepositInfo.userIndex; // scaled by 1e18

    uint EthCostof1ytToken = (1 ether* apy)/ 100 ether;

    uint In1EthHowManyYtToken = 1 ether /  EthCostof1ytToken;
 
    uint totalEthForUsersYtToken  = UserDepositInfo.amount/ In1EthHowManyYtToken;    

   HowMuchUserWillRecieve = (totalEthForUsersYtToken* Earnedin1Year)/1e18; //   user will receive how much they 

  }

  if(HowMuchUserWillRecieve>0) payable(msg.sender).transfer(HowMuchUserWillRecieve);
  


}


// here owner will change the quantity change in stEth token each day.  
// I choose this because with chainlink it will make code even more complex

  function Setup (uint newQuantityOfStEthToday) public {

 require(msg.sender == owner && newQuantityOfStEthToday > 0);

 
 GlobalIndex = newQuantityOfStEthToday;
  

   }

}
