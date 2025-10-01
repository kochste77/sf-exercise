public with sharing class TransactionServiceLayer {

    public static final List<String> TRANSACTION_FIELDS = new List<String>{
            'Account_Number__c',
            'Action_Code__c',
            'Activity_Date__c',
            'Balance_Segment_001_Id__c',
            'Balance_Segment_001_Payment_Change_Date__c',
            'Batch_Sequence__c',
            'Billed_Fee_Amount__c',
            'Branch__c',
            'Comment__c',
            'Confirmatioin_Sequence__c',
            'Confirmation_Number__c',
            'Description__c',
            'Draft_Number__c',
            'Effective_Date__c',
            'Escrow_Amount__c',
            'Fee_Amount__c',
            'Fee_Exempt_Courtesy_Amount__c',
            'Id__c',
            'Interest_Effective_Date__c',
            'Interest_Penalty__c',
            'Last_Transaction_Date__c',
            'Maturity_Loan_Due_Date__c',
            'Micro_Account_Number__c',
            'Micro_Routing_Number__c',
            'New_Balance__c',
            'Post_Date__c',
            'Previous_Available_Balance__c',
            'Processor_User__c',
            'Recurring__c',
            'Sales_Tax_Amount__c',
            'Sequence_Number__c',
            'Source_Code__c',
            'Sub_Source_Code__c',
            'Sub_Source_Description__c',
            'SubAction_Code__c',
            'Tracer_Number__c',
            'Transaction_Amount__c'
        };
    
    public static Transaction__c getTransactionById(Id transactionId) {
        if (transactionId == null) {
            throw new TransactionServiceException('Transaction ID cannot be null');
        }
        
        // Check object-level access
        if (!Schema.sObjectType.Transaction__c.isAccessible()) {
            throw new TransactionServiceException('Insufficient permissions to access Transaction records');
        }
        
        // Get object describe to check field permissions
        Schema.DescribeSObjectResult transactionDescribe = Transaction__c.sObjectType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = transactionDescribe.fields.getMap();
        
        // Build dynamic query with only accessible fields
        Set<String> accessibleFields = getAccessibleFields();
        
        // Build dynamic query string
        String queryString = 'SELECT ' + String.join(new List<String>(accessibleFields), ', ') +
                           ' FROM Transaction__c WHERE Id = :transactionId LIMIT 1';
        
        try {
            List<sObject> transactions = Database.query(queryString);
            return transactions.isEmpty() ? null : (Transaction__c)transactions[0];
            
        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 'Error querying transaction by ID: ' + e.getMessage());
            throw new TransactionServiceException('Failed to retrieve transaction: ' + e.getMessage());
        }
    }

    public static List<Transaction__c> getTransactionsByAccountNumber(String accountNumber) {
        if (String.isBlank(accountNumber)) {
            throw new TransactionServiceException('Account number cannot be null or empty');
        }
        
        // Check object-level access
        if (!Schema.sObjectType.Transaction__c.isAccessible()) {
            throw new TransactionServiceException('Insufficient permissions to access Transaction records');
        }
        
        // Get accessible fields
        Set<String> accessibleFields = getAccessibleFields();
        
        if (!accessibleFields.contains('Account_Number__c')) {
            throw new TransactionServiceException('Insufficient permissions to access Account_Number__c field');
        }
        
        try {
            String queryString = 'SELECT ' + String.join(new List<String>(accessibleFields), ', ') + 
                               ' FROM Transaction__c' +
                               ' WHERE Account_Number__c = :accountNumber' +
                               ' ORDER BY Effective_Date__c DESC, CreatedDate DESC' +
                               ' LIMIT 2000';
            
            return Database.queryWithBinds(queryString, 
                new Map<String, Object>{'accountNumber' => accountNumber}, 
                AccessLevel.USER_MODE);
            
        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 'Error querying by account number: ' + e.getMessage());
            throw new TransactionServiceException('Failed to retrieve transactions by account: ' + e.getMessage());
        }
    }

    public static List<Transaction__c> getTransactionsByDateRange(
        DateTime startDate, 
        DateTime endDate, 
        String dateField, 
        String accountNumber, 
        Integer maxResults
    ) {
        if (startDate == null || endDate == null) {
            throw new TransactionServiceException('Start date and end date cannot be null');
        }
        
        if (startDate > endDate) {
            throw new TransactionServiceException('Start date cannot be after end date');
        }
        
        // Check object-level access
        if (!Schema.sObjectType.Transaction__c.isAccessible()) {
            throw new TransactionServiceException('Insufficient permissions to access Transaction records');
        }
        
        // Get accessible fields
        Set<String> accessibleFields = getAccessibleFields();
        
        if (!accessibleFields.contains(dateField)) {
            throw new TransactionServiceException('Insufficient permissions to access ' + dateField + ' field');
        }
        
        try {
            String queryString = 'SELECT ' + String.join(new List<String>(accessibleFields), ', ') + 
                               ' FROM Transaction__c' +
                               ' WHERE ' + dateField + ' >= :startDate' +
                               ' AND ' + dateField + ' <= :endDate';
            
            Map<String, Object> bindVariables = new Map<String, Object>{
                'startDate' => startDate,
                'endDate' => endDate
            };
            
            // Order by the date field being filtered and creation date
            queryString += ' ORDER BY ' + dateField + ' DESC, CreatedDate DESC LIMIT 2000';
            
            return Database.queryWithBinds(queryString, new Map<String, Object>{
                'startDate' => startDate,
                'endDate' => endDate
            }, AccessLevel.USER_MODE);
            
        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 'Error querying by date range: ' + e.getMessage());
            throw new TransactionServiceException('Failed to retrieve transactions by date range: ' + e.getMessage());
        }
    }

    public static List<Transaction__c> searchTransactions(
        String searchText,
        Map<String, Object> filterCriteria, 
        Integer maxResults
    ) {
        // Check object-level access
        if (!Schema.sObjectType.Transaction__c.isAccessible()) {
            throw new TransactionServiceException('Insufficient permissions to access Transaction records');
        }
        
        // Get accessible fields
        Set<String> accessibleFields = getAccessibleFields();
        
        try {
            // Build SOSL search string
            String searchString = '';
            
            if (String.isNotBlank(searchText)) {
                // Escape special characters and prepare search term
                String escapedSearchText = String.escapeSingleQuotes(searchText.trim());
                searchString = 'FIND \'' + escapedSearchText + '\'';
            } else if (filterCriteria != null && !filterCriteria.isEmpty()) {
                // If no search text but have filters, use a wildcard search
                searchString = 'FIND \'*\'';
            } else {
                throw new TransactionServiceException('Either search text or filter criteria must be provided');
            }
            
            // Add IN clause for Transaction object
            searchString += ' IN ALL FIELDS RETURNING Transaction__c(';
            
            // Add accessible fields to return
            searchString += String.join(new List<String>(accessibleFields), ', ');
            
            // Add WHERE clause if filter criteria provided
            if (filterCriteria != null && !filterCriteria.isEmpty()) {
                List<String> whereConditions = new List<String>();
                
                for (String fieldName : filterCriteria.keySet()) {
                    if (!accessibleFields.contains(fieldName)) {
                        throw new TransactionServiceException('Field not accessible: ' + fieldName);
                    }
                    
                    Object fieldValue = filterCriteria.get(fieldName);
                    
                    if (fieldValue == null) {
                        whereConditions.add(fieldName + ' = null');
                    } else if (fieldValue instanceof String) {
                        String stringValue = String.escapeSingleQuotes((String)fieldValue);
                        whereConditions.add(fieldName + ' = \'' + stringValue + '\'');
                    } else if (fieldValue instanceof Boolean) {
                        whereConditions.add(fieldName + ' = ' + fieldValue);
                    } else if (fieldValue instanceof DateTime) {
                        whereConditions.add(fieldName + ' = ' + ((DateTime)fieldValue).format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
                    } else if (fieldValue instanceof Date) {
                        whereConditions.add(fieldName + ' = ' + ((Date)fieldValue).format());
                    } else {
                        // Handle numeric fields
                        whereConditions.add(fieldName + ' = ' + String.valueOf(fieldValue));
                    }
                }
                
                if (!whereConditions.isEmpty()) {
                    searchString += ' WHERE ' + String.join(whereConditions, ' AND ');
                }
            }
            
            searchString += ' ORDER BY LastModifiedDate DESC LIMIT 2000)';
            System.debug('SOSL Query: ' + searchString);
            
            // Execute SOSL search
            List<List<sObject>> searchResults = Search.query(searchString);
            
            // Extract Transaction records from search results
            List<Transaction__c> transactions = new List<Transaction__c>();
            if (!searchResults.isEmpty() && !searchResults[0].isEmpty()) {
                for (sObject record : searchResults[0]) {
                    transactions.add((Transaction__c)record);
                }
            }
            
            return transactions;
            
        } catch (SearchException e) {
            System.debug(LoggingLevel.ERROR, 'Error in SOSL search: ' + e.getMessage());
            throw new TransactionServiceException('Search failed: ' + e.getMessage());
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Unexpected error in search: ' + e.getMessage());
            throw new TransactionServiceException('Search failed: ' + e.getMessage());
        }
    }
    
    /**
     * Serializes a Transaction__c record to JSON format matching the original external system structure
     * 
     * @param transaction The Transaction__c record to serialize
     * @return JSON string representation of the transaction
     * @throws TransactionServiceException if transaction is null or serialization fails
     */
    public static String serializeTransactionToJson(Transaction__c trx) {
        if (trx == null) {
            throw new TransactionServiceException('Transaction record cannot be null for serialization');
        }
        
        try {
            // Create map to match original JSON structure
            Map<String, Object> transactionMap = new Map<String, Object>();
            
            // Core identifiers - using updated field names
            transactionMap.put('$id', trx.Id__c);
            transactionMap.put('AccountNumber', trx.Account_Number__c);
            transactionMap.put('Id', trx.Id__c);
            
            // Action and source codes
            transactionMap.put('ActionCode', trx.Action_Code__c);
            transactionMap.put('SourceCode', trx.Source_Code__c);
            transactionMap.put('SubActionCode', trx.SubAction_Code__c);
            transactionMap.put('SubSourceCode', trx.Sub_Source_Code__c != null ? Integer.valueOf(trx.Sub_Source_Code__c) : 0);
            transactionMap.put('SubSourceDescription', trx.Sub_Source_Description__c);
            
            // Sequence and numeric fields
            transactionMap.put('SequenceNumber', trx.Sequence_Number__c != null ? Integer.valueOf(trx.Sequence_Number__c) : null);
            transactionMap.put('Branch', trx.Branch__c != null ? Integer.valueOf(trx.Branch__c) : 0);
            transactionMap.put('BatchSequence', trx.Batch_Sequence__c != null ? Integer.valueOf(trx.Batch_Sequence__c) : 0);
            transactionMap.put('ConfirmationSequence', trx.Confirmatioin_Sequence__c != null ? Integer.valueOf(trx.Confirmatioin_Sequence__c) : 0);
            transactionMap.put('ProcessorUser', trx.Processor_User__c != null ? Integer.valueOf(trx.Processor_User__c) : 0);
            transactionMap.put('Recurring', trx.Recurring__c != null ? 1 : 0);
            
            // Date fields
            transactionMap.put('EffectiveDate', formatDateTimeForJson(trx.Effective_Date__c));
            transactionMap.put('PostDate', formatDateTimeForJson(trx.Post_Date__c));
            transactionMap.put('ActivityDate', formatDateTimeForJson(trx.Activity_Date__c));
            transactionMap.put('LastTranDate', formatDateTimeForJson(trx.Last_Transaction_Date__c));
            transactionMap.put('MaturityLoanDueDate', formatDateTimeForJson(trx.Maturity_Loan_Due_Date__c));
            transactionMap.put('InterestEffectiveDate', formatDateTimeForJson(trx.Interest_Effective_Date__c));
            
            // Financial amounts
            transactionMap.put('PreviousAvailableBalance', trx.Previous_Available_Balance__c != null ? trx.Previous_Available_Balance__c : 0.0);
            transactionMap.put('NewBalance', trx.New_Balance__c != null ? trx.New_Balance__c : 0.0);
            transactionMap.put('TransactionAmount', trx.Transaction_Amount__c != null ? trx.Transaction_Amount__c : 0.0);
            transactionMap.put('FeeAmount', trx.Fee_Amount__c != null ? trx.Fee_Amount__c : 0.0);
            transactionMap.put('InterestPenalty', trx.Interest_Penalty__c != null ? trx.Interest_Penalty__c : 0.0);
            transactionMap.put('EscrowAmount', trx.Escrow_Amount__c != null ? trx.Escrow_Amount__c : 0.0);
            transactionMap.put('SalesTaxAmount', trx.Sales_Tax_Amount__c != null ? trx.Sales_Tax_Amount__c : 0.0);
            transactionMap.put('BilledFeeAmount', trx.Billed_Fee_Amount__c != null ? trx.Billed_Fee_Amount__c : 0.0);
            transactionMap.put('FeeExemptCourtesyAmount', trx.Fee_Exempt_Courtesy_Amount__c != null ? trx.Fee_Exempt_Courtesy_Amount__c : 0.0);
            
            // Text fields
            transactionMap.put('Description', trx.Description__c);
            transactionMap.put('Comment', trx.Comment__c);
            transactionMap.put('ConfirmationNumber', trx.Confirmation_Number__c);
            transactionMap.put('TracerNumber', trx.Tracer_Number__c);
            transactionMap.put('DraftNumber', trx.Draft_Number__c != null ? trx.Draft_Number__c : '');
            
            // MICR fields - updated field names
            transactionMap.put('MicrAccountNumber', trx.Micro_Account_Number__c);
            transactionMap.put('MicrRtNumber', trx.Micro_Routing_Number__c != null ? trx.Micro_Routing_Number__c : '');
            
            // Balance segment fields - updated field names
            transactionMap.put('BalSeg001SegmentId', trx.Balance_Segment_001_Id__c != null ? trx.Balance_Segment_001_Id__c : '');
            transactionMap.put('BalSeg001PmtChangeDate', formatDateTimeForJson(trx.Balance_Segment_001_Payment_Change_Date__c));
            
            // Set default values for fields not present in the updated field list but expected in original JSON
            transactionMap.put('IdType', 0);
            transactionMap.put('CommentCode', 0);
            transactionMap.put('TransferCode', 0);
            transactionMap.put('AdjustmentCode', 0);
            transactionMap.put('RegECode', 0);
            transactionMap.put('RegDCheckCode', 0);
            transactionMap.put('RegDTransferCode', 0);
            transactionMap.put('VoidCode', 0);
            transactionMap.put('PostTime', 0);
            transactionMap.put('UserNumber', 0);
            transactionMap.put('UserOverride', 0);
            transactionMap.put('SecurityLevels', 0);
            transactionMap.put('ConsoleNumber', 0);
            transactionMap.put('MemberBranch', '');
            transactionMap.put('BalanceChange', 0.0);
            transactionMap.put('BalSeg001PrevFirstPmtDate', null);
            
            return JSON.serialize(transactionMap, true);
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error serializing transaction to JSON: ' + e.getMessage());
            throw new TransactionServiceException('Failed to serialize transaction: ' + e.getMessage());
        }
    }
    
    /**
     * Helper method to format DateTime fields for JSON serialization
     * Converts to ISO format with timezone offset matching original JSON structure
     * 
     * @param dateTimeValue The DateTime to format
     * @return Formatted string or null if input is null
     */
    private static String formatDateTimeForJson(DateTime dateTimeValue) {
        if (dateTimeValue == null) {
            return null;
        }
        
        // Format as ISO with timezone - matches original format: "2025-08-17T14:38:19.35912-04:00"
        return dateTimeValue.format('yyyy-MM-dd\'T\'HH:mm:ss.SSSXXX');
    }
    
    /**
     * Helper method to format Date fields for JSON serialization
     * 
     * @param dateValue The Date to format
     * @return Formatted string or null if input is null
     */
    private static String formatDateForJson(Date dateValue) {
        if (dateValue == null) {
            return null;
        }
        
        // Convert Date to DateTime at start of day, then format
        DateTime dateTimeValue = DateTime.newInstance(dateValue, Time.newInstance(0, 0, 0, 0));
        return formatDateTimeForJson(dateTimeValue);
    }

    /**
     * Helper method to get accessible fields for the current user
     * 
     * @return Set of accessible field names
     */
    private static Set<String> getAccessibleFields() {
        Schema.DescribeSObjectResult transactionDescribe = Transaction__c.sObjectType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = transactionDescribe.fields.getMap();
        
        Set<String> accessibleFields = new Set<String>();
        
        for (String fieldName : TRANSACTION_FIELDS) {
            Schema.SObjectField field = fieldMap.get(fieldName);
            if (field != null && field.getDescribe().isAccessible()) {
                accessibleFields.add(fieldName);
            }
        }
        
        return accessibleFields;
    }
    
    /**
     * Custom exception class for TransactionService
     */
    public class TransactionServiceException extends Exception {}
}