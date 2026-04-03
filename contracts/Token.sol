pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  mapping(address => mapping(address => uint256)) private allowances;

  address[] private holders;
  /// @dev 1-based index into `holders`; 0 means address is not tracked as a holder.
  mapping(address => uint256) private holderIndexPlusOne;

  mapping(address => uint256) private pendingDividends;

  function allowance(address owner, address spender) external view override returns (uint256) {
    return allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    allowances[from][msg.sender] = allowances[from][msg.sender].sub(value, "Token: allowance");
    _transfer(from, to, value);
    return true;
  }

  function mint() external payable override {
    require(msg.value > 0, "Token: no ETH");
    bool wasHolder = balanceOf[msg.sender] > 0;
    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);
    if (!wasHolder) {
      _addHolder(msg.sender);
    }
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];
    require(amount > 0, "Token: zero balance");
    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);
    _removeHolder(msg.sender);
    dest.transfer(amount);
  }

  function getNumTokenHolders() external view override returns (uint256) {
    return holders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > holders.length) {
      return address(0);
    }
    return holders[index.sub(1)];
  }

  function recordDividend() external payable override {
    require(msg.value > 0, "Token: empty dividend");
    require(totalSupply > 0, "Token: no supply");
    uint256 payout = msg.value;
    uint256 supply = totalSupply;
    uint256 len = holders.length;
    for (uint256 i = 0; i < len; i = i.add(1)) {
      address h = holders[i];
      uint256 bal = balanceOf[h];
      if (bal == 0) {
        continue;
      }
      uint256 share = bal.mul(payout).div(supply);
      if (share > 0) {
        pendingDividends[h] = pendingDividends[h].add(share);
      }
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return pendingDividends[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = pendingDividends[msg.sender];
    pendingDividends[msg.sender] = 0;
    if (amount > 0) {
      dest.transfer(amount);
    }
  }

  function _transfer(address from, address to, uint256 value) internal {
    balanceOf[from] = balanceOf[from].sub(value, "Token: balance");
    balanceOf[to] = balanceOf[to].add(value);

    if (balanceOf[from] == 0) {
      _removeHolder(from);
    }
    if (holderIndexPlusOne[to] == 0 && balanceOf[to] > 0) {
      _addHolder(to);
    }
  }

  function _addHolder(address account) internal {
    require(account != address(0), "Token: holder zero");
    if (holderIndexPlusOne[account] != 0) {
      return;
    }
    holders.push(account);
    holderIndexPlusOne[account] = holders.length;
  }

  function _removeHolder(address account) internal {
    uint256 idxPlusOne = holderIndexPlusOne[account];
    if (idxPlusOne == 0) {
      return;
    }
    uint256 idx = idxPlusOne.sub(1);
    uint256 lastIdx = holders.length.sub(1);
    if (idx != lastIdx) {
      address last = holders[lastIdx];
      holders[idx] = last;
      holderIndexPlusOne[last] = idxPlusOne;
    }
    holders.pop();
    holderIndexPlusOne[account] = 0;
  }
}
