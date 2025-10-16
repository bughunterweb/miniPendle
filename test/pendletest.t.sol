// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;
import {Test, console2} from "forge-std/Test.sol";
import "../src/miniPendle.sol";
import "../src/PTtoken.sol";
import "../src/YTtoken.sol";

contract MiniPendleTest is Test {
    MiniPendle pendle;
    PTtoken pt;
    YTtoken yt;
    address user = address(0x1234);

    uint256 depositIdPT;
    uint256 depositIdYT;

    function setUp() public {
        // Deploy MiniPendle with 5% APY (5e18 scaled)
        pendle = new MiniPendle(5e18);

        // Get deployed token references
        pt = pendle.PT_token();
        yt = pendle.YT_token();

        // Give user some ETH
        vm.deal(user, 10 ether);
       // Give protocol some ETH
       vm.deal(address(pendle), 1000 ether);
    }



    function testPTWithdraw() public {
        // Deposit PT first
        vm.prank(user);
        pendle.deposit{value: .95 ether}(address(pt));
        depositIdPT = uint256(keccak256(abi.encodePacked(user, block.timestamp)));

        // Fast forward 365 days
        vm.warp(block.timestamp + 365 days);

        uint256 ethBefore = user.balance;

        // Withdraw PT
        vm.prank(user);
        pendle.withdraw(depositIdPT);

        uint256 ethAfter = user.balance;
        console2.log("ETH received from PT withdraw:", ethAfter - ethBefore);
    }






    function testYTWithdraw() public {
        // Deposit YT first
        vm.prank(user);

        pendle.deposit{value: .2 ether}(address(yt));
        depositIdYT = uint256(keccak256(abi.encodePacked(user, block.timestamp)));

        // Simulate yield: change the GlobalIndex
        pendle.Setup(1.5e18);

        // Fast forward 352 days to be within withdraw window
        vm.warp(block.timestamp + 352 days);

        uint256 ethBefore = user.balance;

        // Withdraw YT
        vm.prank(user);
        pendle.withdraw(depositIdYT);

        uint256 ethAfter = user.balance;
        console2.log("ETH received from YT withdraw:", ethAfter - ethBefore);
              
    }
}
