
public with sharing class PaymentController {

    @AuraEnabled
    public static Id createPayment(
        Id orderId,
        Decimal amount,
        String paymentMethod,
        Date paymentDate,
        String transactionReference
    ) {

        // Validate Order Id
        if (orderId == null) {
            throw new AuraHandledException(
                'Please select an Order.'
            );
        }

        // Validate Order Id belongs to Order__c
        if (orderId.getSObjectType() != Order__c.SObjectType) {
            throw new AuraHandledException(
                'Invalid Order Id.'
            );
        }

        // Check whether Order exists
        List<Order__c> orders = [
            SELECT Id
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];

        if (orders.isEmpty()) {
            throw new AuraHandledException(
                'The selected Order does not exist.'
            );
        }

        // Validate Payment Amount
        if (amount == null || amount <= 0) {
            throw new AuraHandledException(
                'Payment amount must be greater than zero.'
            );
        }

        // Validate Payment Date
        if (paymentDate == null) {
            throw new AuraHandledException(
                'Please select a Payment Date.'
            );
        }

        // Validate Payment Method
        if (String.isBlank(paymentMethod)) {
            throw new AuraHandledException(
                'Please select a Payment Method.'
            );
        }

        // Get active Payment Method picklist values
        List<Schema.PicklistEntry> paymentMethods =
            Payment__c.Payment_Method__c
                .getDescribe()
                .getPicklistValues();

        Boolean isValidPaymentMethod = false;

        for (Schema.PicklistEntry entry : paymentMethods) {

            if (
                entry.isActive() &&
                entry.getValue() == paymentMethod
            ) {
                isValidPaymentMethod = true;
                break;
            }
        }

        if (!isValidPaymentMethod) {
            throw new AuraHandledException(
                'Invalid Payment Method.'
            );
        }

        // Create Payment Record
        Payment__c payment = new Payment__c();

        payment.Order__c = orderId;
        payment.Amount__c = amount;
        payment.Payment_Method__c = paymentMethod;
        payment.Payment_Date__c = paymentDate;
        payment.Payment_Status__c = 'Pending';
        payment.Transaction_Reference__c =
            transactionReference;

        // Insert Payment
        insert payment;

        // Return Payment Id
        return payment.Id;
    }
}
