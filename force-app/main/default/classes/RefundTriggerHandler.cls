
public with sharing class RefundTriggerHandler {

    public static void updatePaymentStatus(
        List<Refund__c> newRefunds,
        Map<Id, Refund__c> oldMap
    ) {

        // 1. Collect Payment Ids from newly Processed Refunds
        Set<Id> paymentIds = new Set<Id>();

        for (Refund__c refund : newRefunds) {

            Refund__c oldRefund = oldMap.get(refund.Id);

            if (
                refund.Refund_Status__c == 'Processed' &&
                oldRefund.Refund_Status__c != 'Processed' &&
                refund.Payment__c != null
            ) {
                paymentIds.add(refund.Payment__c);
            }
        }

        // 2. Stop if no Payment needs checking
        if (paymentIds.isEmpty()) {
            return;
        }

        // 3. Get related Payments
        Map<Id, Payment__c> payments = new Map<Id, Payment__c>([
            SELECT Id, Amount__c, Payment_Status__c
            FROM Payment__c
            WHERE Id IN :paymentIds
        ]);

        // 4. Calculate total Processed Refunds
        Map<Id, Decimal> processedRefundTotals =
            new Map<Id, Decimal>();

        for (AggregateResult result : [
            SELECT Payment__c paymentId,
                   SUM(Refund_Amount__c) totalAmount
            FROM Refund__c
            WHERE Payment__c IN :paymentIds
            AND Refund_Status__c = 'Processed'
            GROUP BY Payment__c
        ]) {

            Id paymentId = (Id) result.get('paymentId');

            Decimal totalAmount =
                (Decimal) result.get('totalAmount');

            processedRefundTotals.put(
                paymentId,
                totalAmount
            );
        }

        // 5. Update Payment Status for Full Refunds
        List<Payment__c> paymentsToUpdate =
            new List<Payment__c>();

        for (Id paymentId : payments.keySet()) {

            Payment__c payment = payments.get(paymentId);

            Decimal processedTotal =
                processedRefundTotals.containsKey(paymentId)
                ? processedRefundTotals.get(paymentId)
                : 0;

            if (
                processedTotal >= payment.Amount__c &&
                payment.Payment_Status__c != 'Refunded'
            ) {

                payment.Payment_Status__c = 'Refunded';

                paymentsToUpdate.add(payment);
            }
        }

        // 6. Update Payments
        if (!paymentsToUpdate.isEmpty()) {
            update paymentsToUpdate;
        }
    }
}
