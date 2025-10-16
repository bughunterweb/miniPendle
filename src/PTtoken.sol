import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
contract PTtoken is ERC20 {
    address public minter;

    constructor(string memory name, string memory symbol) ERC20(name, symbol) {
        minter = msg.sender; // The deployer (MiniPendle) will become the minter
    }

    function mint(address to, uint256 amount) external {
        require(msg.sender == minter, "Not authorized to mint");
        _mint(to, amount);
    }


   function burn(address to, uint256 amount) external {
        require(msg.sender == minter, "Not authorized to mint");
        _burn(to, amount);
    }




}
