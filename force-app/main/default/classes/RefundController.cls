
public with sharing class RefundController {

    @AuraEnabled
    public static Id createRefund(
        Id paymentId,
        Decimal refundAmount,
        Date refundDate,
        String refundReason,
        String refundReference
    ) {

        // 1. Validate Payment Id
        if (paymentId == null) {
            throw new AuraHandledException(
                'Please select a Payment.'
            );
        }

        // 2. Validate Payment Id type
        if (
            paymentId.getSObjectType() !=
            Payment__c.SObjectType
        ) {
            throw new AuraHandledException(
                'Invalid Payment Id.'
            );
        }

        // 3. Validate Refund Amount
        if (
            refundAmount == null ||
            refundAmount <= 0
        ) {
            throw new AuraHandledException(
                'Refund amount must be greater than zero.'
            );
        }

        // 4. Get Payment and lock its record
        List<Payment__c> payments = [
            SELECT Id, Amount__c, Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
            FOR UPDATE
        ];

        if (payments.isEmpty()) {
            throw new AuraHandledException(
                'The selected Payment does not exist.'
            );
        }

        Payment__c payment = payments[0];

        // 5. Only Paid Payments can be refunded
        if (payment.Payment_Status__c != 'Paid') {
            throw new AuraHandledException(
                'Only Paid Payments can be refunded.'
            );
        }

        // 6. Calculate existing refund reservations
        AggregateResult[] refundResults = [
            SELECT SUM(Refund_Amount__c) totalAmount
            FROM Refund__c
            WHERE Payment__c = :paymentId
            AND Refund_Status__c IN (
                'Pending',
                'Processed'
            )
        ];

        Decimal reservedAmount =
            (Decimal) refundResults[0].get('totalAmount');

        if (reservedAmount == null) {
            reservedAmount = 0;
        }

        // 7. Calculate remaining refundable amount
        Decimal remainingAmount =
            payment.Amount__c - reservedAmount;

        // 8. Prevent excess refund
        if (refundAmount > remainingAmount) {
            throw new AuraHandledException(
                'Refund amount exceeds the remaining refundable amount.'
            );
        }

        // 9. Create Refund Record
        Refund__c refund = new Refund__c();

        refund.Payment__c = paymentId;
        refund.Refund_Amount__c = refundAmount;
        refund.Refund_Date__c =
            refundDate == null ? Date.today() : refundDate;
        refund.Refund_Status__c = 'Pending';
        refund.Refund_Reason__c = refundReason;
        refund.Refund_Reference__c = refundReference;

        insert refund;

        // 10. Return Refund Record Id
        return refund.Id;
    }
  
    // Wrapper for Refundable Payment information
    public class RefundablePaymentWrapper {

        @AuraEnabled
        public Id paymentId { get; set; }

        @AuraEnabled
        public String paymentNumber { get; set; }

        @AuraEnabled
        public Decimal paymentAmount { get; set; }

        @AuraEnabled
        public Date paymentDate { get; set; }

        @AuraEnabled
        public Decimal remainingAmount { get; set; }
    }

    // Get Payments that still have refundable amount
    @AuraEnabled(cacheable=true)
    public static List<RefundablePaymentWrapper>
        getRefundablePayments() {

        // 1. Get Paid Payments
        List<Payment__c> payments = [
            SELECT Id,
                   Name,
                   Amount__c,
                   Payment_Date__c
            FROM Payment__c
            WHERE Payment_Status__c = 'Paid'
            ORDER BY Payment_Date__c DESC
        ];

        List<RefundablePaymentWrapper> result =
            new List<RefundablePaymentWrapper>();

        if (payments.isEmpty()) {
            return result;
        }

        // 2. Collect Payment Ids
        Set<Id> paymentIds = new Set<Id>();

        for (Payment__c payment : payments) {
            paymentIds.add(payment.Id);
        }

        // 3. Calculate reserved Refund amounts
        Map<Id, Decimal> reservedAmounts =
            new Map<Id, Decimal>();

        for (AggregateResult ar : [
            SELECT Payment__c paymentId,
                   SUM(Refund_Amount__c) totalAmount
            FROM Refund__c
            WHERE Payment__c IN :paymentIds
            AND Refund_Status__c IN ('Pending', 'Processed')
            GROUP BY Payment__c
        ]) {

            Id paymentId = (Id) ar.get('paymentId');

            Decimal totalAmount =
                (Decimal) ar.get('totalAmount');

            reservedAmounts.put(
                paymentId,
                totalAmount
            );
        }

        // 4. Calculate remaining refundable amount
        for (Payment__c payment : payments) {

            Decimal reservedAmount =
                reservedAmounts.containsKey(payment.Id)
                ? reservedAmounts.get(payment.Id)
                : 0;

            Decimal remainingAmount =
                payment.Amount__c - reservedAmount;

            // Only show Payments with refundable balance
            if (remainingAmount > 0) {

                RefundablePaymentWrapper wrapper =
                    new RefundablePaymentWrapper();

                wrapper.paymentId = payment.Id;
                wrapper.paymentNumber = payment.Name;
                wrapper.paymentAmount = payment.Amount__c;
                wrapper.paymentDate = payment.Payment_Date__c;
                wrapper.remainingAmount = remainingAmount;

                result.add(wrapper);
            }
        }

        return result;
    }

}
