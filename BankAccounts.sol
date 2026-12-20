// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract BankAccount {
    address public owner;
    uint public balance;

    enum Extra { NotBorrow, Borrow }

    struct BorrowingStatus {
        address add;
        Extra status;
    }

    BorrowingStatus public borrowingStatus;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external virtual payable {
        require(msg.value > 0, "Deposit must be greater than zero");

        balance += msg.value;
    }

    function withdraw(uint _amount) public virtual {
        require(msg.sender == owner, "You are not the real Owner");
        require(_amount > 0, "Amount must be greater than zero");
        require(balance >= _amount, "Insufficient balance");

        balance -= _amount;

        (bool success,) = payable(msg.sender).call{value: _amount}("");
        require(success, "Transfer failed");
    }

    function checkBalance() external view returns (uint) {
        return balance;
    }
}

contract SavingsAccount is BankAccount {
    uint public minimumBalance = 1 ether;
    uint public interestRate = 5;

    function withdraw(uint _amount) public override {
        require(msg.sender == owner, "Not the owner");
        require(balance >= _amount, "Insufficient balance");
        require(
            balance - _amount >= minimumBalance,
            "Minimum balance required"
        );

        super.withdraw(_amount);
    }

    function calculateInterest() public view returns (uint) {
        return (balance * interestRate) / 100;
    }
}

contract CurrentAccount is BankAccount {
    uint public borrow = 1 ether;
    uint public borrowedAmount;

    function creditBalance() public view returns (uint) {
        return balance + (borrow - borrowedAmount);
    }

    function deposit() external payable override {
        require(msg.value > 0, "Deposit must be greater than zero");

        if (borrowedAmount > 0) {
            uint repayment = msg.value;

            if (repayment >= borrowedAmount) {
                repayment = borrowedAmount;
            }

            borrowedAmount -= repayment;
            storeBorrow += repayment;

            if (borrowedAmount == 0) {
                borrowingStatus.status = Extra.NotBorrow;
            }

            balance += msg.value - repayment;
        } else {
            balance += msg.value;
        }
    }

    uint public storeBorrow;

    function withdraw(uint _amount) public override {
        require(msg.sender == owner, "Not the owner");
        require(_amount > 0, "Amount must be greater than zero");
        require(_amount <= creditBalance(), "Insufficient credit");

        if (_amount > balance) {
            uint amountBorrowed = _amount - balance;

            borrowedAmount += amountBorrowed;

            borrowingStatus.add = msg.sender;
            borrowingStatus.status = Extra.Borrow;

            balance = 0;
        } else {
            balance -= _amount;
        }

        (bool success,) = payable(msg.sender).call{value: _amount}("");
        require(success, "Transfer failed");
    }
}

contract FixedDepositAccount is BankAccount {}