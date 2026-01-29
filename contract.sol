// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract MiniStaking {
    IERC20 public stakingToken;
    IERC20 public rewardToken;
    
    uint256 public constant APY = 10;
    uint256 public constant SECONDS_PER_YEAR = 31536000;
    uint256 public constant LOCK_PERIOD = 7 days;
    
    mapping(address => uint256) public stakedAmount;
    mapping(address => uint256) public lastUpdateTime;
    mapping(address => uint256) public rewards;
    mapping(address => uint256) public lockEndTime;
    
    uint256 public totalStaked;
    
    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount, uint256 reward);
    event RewardsClaimed(address indexed user, uint256 amount);
    
    constructor(address _token) {
        stakingToken = IERC20(_token);
        rewardToken = IERC20(_token);
    }
    
    function stake(uint256 amount) external {
        require(amount > 0, "Cannot stake 0");
        _updateReward(msg.sender);
        
        stakedAmount[msg.sender] += amount;
        totalStaked += amount;
        lockEndTime[msg.sender] = block.timestamp + LOCK_PERIOD;
        lastUpdateTime[msg.sender] = block.timestamp;
        
        stakingToken.transferFrom(msg.sender, address(this), amount);
        emit Staked(msg.sender, amount);
    }
    
    function unstake(uint256 amount) external {
        require(amount > 0, "Cannot unstake 0");
        require(stakedAmount[msg.sender] >= amount, "Insufficient stake");
        require(block.timestamp >= lockEndTime[msg.sender], "Lock period active");
        
        _updateReward(msg.sender);
        
        stakedAmount[msg.sender] -= amount;
        totalStaked -= amount;
        
        uint256 reward = rewards[msg.sender];
        rewards[msg.sender] = 0;
        
        stakingToken.transfer(msg.sender, amount);
        if (reward > 0) {
            rewardToken.transfer(msg.sender, reward);
        }
        
        emit Unstaked(msg.sender, amount, reward);
    }
    
    function claimRewards() external {
        _updateReward(msg.sender);
        uint256 reward = rewards[msg.sender];
        require(reward > 0, "No rewards");
        
        rewards[msg.sender] = 0;
        rewardToken.transfer(msg.sender, reward);
        emit RewardsClaimed(msg.sender, reward);
    }
    
    function getStakedBalance(address user) external view returns (uint256) {
        return stakedAmount[user];
    }
    
    function getPendingRewards(address user) external view returns (uint256) {
        if (stakedAmount[user] == 0) return rewards[user];
        uint256 timePassed = block.timestamp - lastUpdateTime[user];
        uint256 reward = (stakedAmount[user] * APY * timePassed) / (100 * SECONDS_PER_YEAR);
        return rewards[user] + reward;
    }
    
    function getLockEndTime(address user) external view returns (uint256) {
        return lockEndTime[user];
    }
    
    function _updateReward(address user) internal {
        if (stakedAmount[user] > 0) {
            uint256 timePassed = block.timestamp - lastUpdateTime[user];
            if (timePassed > 0) {
                uint256 reward = (stakedAmount[user] * APY * timePassed) / (100 * SECONDS_PER_YEAR);
                rewards[user] += reward;
            }
        }
        lastUpdateTime[user] = block.timestamp;
    }
}
