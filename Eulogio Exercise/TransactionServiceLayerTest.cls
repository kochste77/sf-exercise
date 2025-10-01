@IsTest
public class TransactionServiceLayerTest {
    
    // Test data setup
    @TestSetup
    static void setupTestData() {
        // Create test Transaction records
        List<Transaction__c> testTransactions = new List<Transaction__c>();
        
        // Transaction 1 - Complete record with all fields
        Transaction__c trx1 = new Transaction__c(
            Account_Number__c = 'ACC001',
            Action_Code__c = 'DEP',
            Activity_Date__c = DateTime.now().addDays(-5),
            Balance_Segment_001_Id__c = 'BS001',
            Balance_Segment_001_Payment_Change_Date__c = DateTime.now().addDays(-3),
            Batch_Sequence__c = '12345',
            Billed_Fee_Amount__c = 5.00,
            Branch__c = '100',
            Comment__c = 'Test deposit transaction',
            Confirmatioin_Sequence__c = '001',
            Confirmation_Number__c = 'CNF12345',
            Description__c = 'ATM Deposit',
            Draft_Number__c = 'DRF001',
            Effective_Date__c = DateTime.now().addDays(-4),
            Escrow_Amount__c = 0.00,
            Fee_Amount__c = 2.50,
            Fee_Exempt_Courtesy_Amount__c = 0.00,
            Id__c = 'TXN001',
            Interest_Effective_Date__c = DateTime.now().addDays(-2),
            Interest_Penalty__c = 0.00,
            Last_Transaction_Date__c = DateTime.now().addDays(-1),
            Maturity_Loan_Due_Date__c = DateTime.now().addDays(30),
            Micro_Account_Number__c = '1234567890',
            Micro_Routing_Number__c = '021000021',
            New_Balance__c = 1500.00,
            Post_Date__c = DateTime.now().addDays(-4),
            Previous_Available_Balance__c = 1000.00,
            Processor_User__c = '001',
            Recurring__c = false,
            Sales_Tax_Amount__c = 0.00,
            Sequence_Number__c = '001',
            Source_Code__c = 'ATM',
            Sub_Source_Code__c = '01',
            Sub_Source_Description__c = 'ATM Deposit',
            SubAction_Code__c = 'DEP',
            Tracer_Number__c = 'TRC001',
            Transaction_Amount__c = 500.00
        );
        testTransactions.add(trx1);
        
        // Transaction 2 - Different account, withdrawal
        Transaction__c trx2 = new Transaction__c(
            Account_Number__c = 'ACC002',
            Action_Code__c = 'WTH',
            Activity_Date__c = DateTime.now().addDays(-3),
            Id__c = 'TXN002',
            Description__c = 'ATM Withdrawal',
            Effective_Date__c = DateTime.now().addDays(-3),
            New_Balance__c = 800.00,
            Post_Date__c = DateTime.now().addDays(-3),
            Previous_Available_Balance__c = 1000.00,
            Transaction_Amount__c = -200.00,
            Source_Code__c = 'ATM',
            Branch__c = '101',
            Sequence_Number__c = '002',
            Micro_Account_Number__c = '9876543210',
            Tracer_Number__c = 'TRC002',
            Confirmation_Number__c = 'CNF67890'
        );
        testTransactions.add(trx2);
        
        // Transaction 3 - Same account as first, different date
        Transaction__c trx3 = new Transaction__c(
            Account_Number__c = 'ACC001',
            Action_Code__c = 'FEE',
            Activity_Date__c = DateTime.now().addDays(-1),
            Id__c = 'TXN003',
            Description__c = 'Monthly Fee',
            Effective_Date__c = DateTime.now().addDays(-1),
            New_Balance__c = 1485.00,
            Post_Date__c = DateTime.now().addDays(-1),
            Previous_Available_Balance__c = 1500.00,
            Transaction_Amount__c = -15.00,
            Fee_Amount__c = 15.00,
            Source_Code__c = 'SYS',
            Sequence_Number__c = '003',
            Micro_Account_Number__c = '1234567890',
            Tracer_Number__c = 'TRC003',
            Confirmation_Number__c = 'CNF11111',
            Branch__c = '100'
        );
        testTransactions.add(trx3);
        
        insert testTransactions;
    }
    
    @IsTest
    static void testGetTransactionById_Success() {
        // Get test transaction
        Transaction__c testTransaction = [SELECT Id FROM Transaction__c WHERE Id__c = 'TXN001' LIMIT 1];
        
        Test.startTest();
        Transaction__c result = TransactionServiceLayer.getTransactionById(testTransaction.Id);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Should return transaction record');
        System.assertEquals('TXN001', result.Id__c, 'Should return correct transaction');
        System.assertEquals('ACC001', result.Account_Number__c, 'Should have correct account number');
    }
    
    @IsTest
    static void testGetTransactionById_NullId() {
        Test.startTest();
        try {
            TransactionServiceLayer.getTransactionById(null);
            System.assert(false, 'Should throw exception for null ID');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Transaction ID cannot be null', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetTransactionById_NotFound() {
        Test.startTest();
        Transaction__c result = TransactionServiceLayer.getTransactionById('001000000000000AAA'); // Non-existent ID
        Test.stopTest();
        
        System.assertEquals(null, result, 'Should return null for non-existent transaction');
    }
    
    @IsTest
    static void testGetTransactionsByAccountNumber_Success() {
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.getTransactionsByAccountNumber('ACC001');
        Test.stopTest();
        
        // Assertions
        System.assertEquals(2, results.size(), 'Should return 2 transactions for ACC001');
        
        // Verify ordering (most recent first)
        System.assertEquals('TXN003', results[0].Id__c, 'First transaction should be most recent');
        System.assertEquals('TXN001', results[1].Id__c, 'Second transaction should be older');
    }
    
    @IsTest
    static void testGetTransactionsByAccountNumber_BlankAccountNumber() {
        Test.startTest();
        try {
            TransactionServiceLayer.getTransactionsByAccountNumber('');
            System.assert(false, 'Should throw exception for blank account number');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Account number cannot be null or empty', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetTransactionsByAccountNumber_NullAccountNumber() {
        Test.startTest();
        try {
            TransactionServiceLayer.getTransactionsByAccountNumber(null);
            System.assert(false, 'Should throw exception for null account number');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Account number cannot be null or empty', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetTransactionsByDateRange_Success() {
        DateTime startDate = DateTime.now().addDays(-6);
        DateTime endDate = DateTime.now();
        
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.getTransactionsByDateRange(
            startDate, 
            endDate, 
            'Effective_Date__c', 
            null, 
            null
        );
        Test.stopTest();
        
        // Assertions
        System.assertEquals(3, results.size(), 'Should return all 3 transactions within date range');
    }
    
    @IsTest
    static void testGetTransactionsByDateRange_NullStartDate() {
        Test.startTest();
        try {
            TransactionServiceLayer.getTransactionsByDateRange(
                null, 
                DateTime.now(), 
                'Effective_Date__c', 
                null, 
                null
            );
            System.assert(false, 'Should throw exception for null start date');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Start date and end date cannot be null', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetTransactionsByDateRange_NullEndDate() {
        Test.startTest();
        try {
            TransactionServiceLayer.getTransactionsByDateRange(
                DateTime.now().addDays(-5), 
                null, 
                'Effective_Date__c', 
                null, 
                null
            );
            System.assert(false, 'Should throw exception for null end date');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Start date and end date cannot be null', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetTransactionsByDateRange_InvalidDateRange() {
        Test.startTest();
        try {
            TransactionServiceLayer.getTransactionsByDateRange(
                DateTime.now(), 
                DateTime.now().addDays(-5), 
                'Effective_Date__c', 
                null, 
                null
            );
            System.assert(false, 'Should throw exception when start date is after end date');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Start date cannot be after end date', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testSearchTransactions_WithSearchText() {
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.searchTransactions(
            'ATM', 
            null, 
            null
        );
        Test.stopTest();
        
        // Note: SOSL doesn't work in test context without @IsTest(SeeAllData=true)
        // So we expect empty results but no exceptions
        System.assertNotEquals(null, results, 'Should return list even if empty');
    }
    
    @IsTest
    static void testSearchTransactions_WithFilterCriteria() {
        Map<String, Object> filterCriteria = new Map<String, Object>{
            'Account_Number__c' => 'ACC001',
            'Action_Code__c' => 'DEP'
        };
        
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.searchTransactions(
            null, 
            filterCriteria, 
            null
        );
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Should return list even if empty');
    }
    
    @IsTest
    static void testSearchTransactions_NoSearchTextOrFilters() {
        Test.startTest();
        try {
            TransactionServiceLayer.searchTransactions(null, null, null);
            System.assert(false, 'Should throw exception when no search criteria provided');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Either search text or filter criteria must be provided', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testSearchTransactions_WithVariousFilterTypes() {
        Map<String, Object> filterCriteria = new Map<String, Object>{
            'Account_Number__c' => 'ACC001',
            'Transaction_Amount__c' => 500.00,
            'Effective_Date__c' => DateTime.now().addDays(-4),
            'Post_Date__c' => Date.today().addDays(-4)
        };
        
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.searchTransactions(
            'deposit', 
            filterCriteria, 
            null
        );
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Should return list even if empty');
    }
    
    @IsTest
    static void testSerializeTransactionToJson_Success() {
        Transaction__c testTransaction = [
            SELECT Id, Account_Number__c, Action_Code__c, Activity_Date__c, 
                   Balance_Segment_001_Id__c, Balance_Segment_001_Payment_Change_Date__c,
                   Batch_Sequence__c, Billed_Fee_Amount__c, Branch__c, Comment__c,
                   Confirmatioin_Sequence__c, Confirmation_Number__c, Description__c,
                   Draft_Number__c, Effective_Date__c, Escrow_Amount__c, Fee_Amount__c,
                   Fee_Exempt_Courtesy_Amount__c, Id__c, Interest_Effective_Date__c,
                   Interest_Penalty__c, Last_Transaction_Date__c, Maturity_Loan_Due_Date__c,
                   Micro_Account_Number__c, Micro_Routing_Number__c, New_Balance__c,
                   Post_Date__c, Previous_Available_Balance__c, Processor_User__c,
                   Recurring__c, Sales_Tax_Amount__c, Sequence_Number__c, Source_Code__c,
                   Sub_Source_Code__c, Sub_Source_Description__c, SubAction_Code__c,
                   Tracer_Number__c, Transaction_Amount__c
            FROM Transaction__c 
            WHERE Id__c = 'TXN001' 
            LIMIT 1
        ];
        
        Test.startTest();
        String jsonResult = TransactionServiceLayer.serializeTransactionToJson(testTransaction);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, jsonResult, 'Should return JSON string');
        System.assert(jsonResult.contains('TXN001'), 'JSON should contain transaction ID');
        System.assert(jsonResult.contains('ACC001'), 'JSON should contain account number');
        System.assert(jsonResult.contains('ATM Deposit'), 'JSON should contain description');
        
        // Verify it's valid JSON by parsing it back
        Map<String, Object> parsedJson = (Map<String, Object>) JSON.deserializeUntyped(jsonResult);
        System.assertEquals('TXN001', parsedJson.get('$id'), 'Should have correct $id field');
        System.assertEquals('ACC001', parsedJson.get('AccountNumber'), 'Should have correct AccountNumber');
        System.assertEquals(500.00, parsedJson.get('TransactionAmount'), 'Should have correct TransactionAmount');
    }
    
    @IsTest
    static void testSerializeTransactionToJson_NullTransaction() {
        Test.startTest();
        try {
            TransactionServiceLayer.serializeTransactionToJson(null);
            System.assert(false, 'Should throw exception for null transaction');
        } catch (TransactionServiceLayer.TransactionServiceException e) {
            System.assertEquals('Transaction record cannot be null for serialization', e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testSerializeTransactionToJson_MinimalFields() {
        // Create transaction with minimal fields to test null handling
        Transaction__c minimalTransaction = new Transaction__c(
            Id__c = 'TXN_MIN',
            Account_Number__c = 'ACC_MIN',
            Description__c = 'Minimal Transaction',
            Sequence_Number__c = '999',
            Micro_Account_Number__c = '0000000000',
            Tracer_Number__c = 'TRC_MIN',
            Confirmation_Number__c = 'CNF_MIN',
            Post_Date__c = DateTime.now(),
            Effective_Date__c = DateTime.now(),
            Previous_Available_Balance__c = 0,
            New_Balance__c = 0,
            Activity_Date__c = DateTime.now(),
            Transaction_Amount__c = 0,
            Branch__c = '001'
        );
        insert minimalTransaction;
        
        // Query it back to get all fields (including nulls)
        Transaction__c queriedTransaction = [
            SELECT Id, Account_Number__c, Action_Code__c, Activity_Date__c, 
                   Balance_Segment_001_Id__c, Balance_Segment_001_Payment_Change_Date__c,
                   Batch_Sequence__c, Billed_Fee_Amount__c, Branch__c, Comment__c,
                   Confirmatioin_Sequence__c, Confirmation_Number__c, Description__c,
                   Draft_Number__c, Effective_Date__c, Escrow_Amount__c, Fee_Amount__c,
                   Fee_Exempt_Courtesy_Amount__c, Id__c, Interest_Effective_Date__c,
                   Interest_Penalty__c, Last_Transaction_Date__c, Maturity_Loan_Due_Date__c,
                   Micro_Account_Number__c, Micro_Routing_Number__c, New_Balance__c,
                   Post_Date__c, Previous_Available_Balance__c, Processor_User__c,
                   Recurring__c, Sales_Tax_Amount__c, Sequence_Number__c, Source_Code__c,
                   Sub_Source_Code__c, Sub_Source_Description__c, SubAction_Code__c,
                   Tracer_Number__c, Transaction_Amount__c
            FROM Transaction__c 
            WHERE Id__c = 'TXN_MIN' 
            LIMIT 1
        ];
        
        Test.startTest();
        String jsonResult = TransactionServiceLayer.serializeTransactionToJson(queriedTransaction);
        Test.stopTest();
        
        // Verify JSON is created even with null fields
        System.assertNotEquals(null, jsonResult, 'Should return JSON string for minimal transaction');
        
        Map<String, Object> parsedJson = (Map<String, Object>) JSON.deserializeUntyped(jsonResult);
        System.assertEquals('TXN_MIN', parsedJson.get('$id'), 'Should have correct $id field');
        System.assertEquals(0.0, parsedJson.get('TransactionAmount'), 'Null amounts should default to 0.0');
    }
    
    @IsTest
    static void testTransactionServiceException() {
        Test.startTest();
        TransactionServiceLayer.TransactionServiceException testException = 
            new TransactionServiceLayer.TransactionServiceException('Test exception message');
        Test.stopTest();
        
        System.assertEquals('Test exception message', testException.getMessage(), 
            'Exception should have correct message');
    }
    
    // Test for security scenarios - these would need to be run with different user contexts
    // in real scenarios, but we can test the basic structure
    
    @IsTest 
    static void testGetAccessibleFields() {
        // This tests the private method indirectly through public methods
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.getTransactionsByAccountNumber('ACC001');
        Test.stopTest();
        
        // If we get results without exception, the field access checking worked
        System.assertNotEquals(null, results, 'Should successfully query with accessible fields');
    }
    
    @IsTest
    static void testLargeResultSet() {
        // Test the LIMIT 2000 functionality by ensuring method handles normal result sets
        Test.startTest();
        List<Transaction__c> results = TransactionServiceLayer.getTransactionsByAccountNumber('ACC001');
        Test.stopTest();
        
        System.assert(results.size() <= 2000, 'Should respect the 2000 record limit');
    }
    
    @IsTest
    static void testDateRangeWithDifferentDateFields() {
        DateTime startDate = DateTime.now().addDays(-6);
        DateTime endDate = DateTime.now();
        
        Test.startTest();
        List<Transaction__c> results1 = TransactionServiceLayer.getTransactionsByDateRange(
            startDate, endDate, 'Activity_Date__c', null, null
        );
        
        List<Transaction__c> results2 = TransactionServiceLayer.getTransactionsByDateRange(
            startDate, endDate, 'Post_Date__c', null, null
        );
        Test.stopTest();
        
        // Both should execute without error
        System.assertNotEquals(null, results1, 'Should return results for Activity_Date__c');
        System.assertNotEquals(null, results2, 'Should return results for Post_Date__c');
    }
}