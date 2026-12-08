
public with sharing class PaymentTriggerHandler {

    public static void updateOrderStatus(
        List<Payment__c> newPayments,
        Map<Id, Payment__c> oldPaymentMap
    ) {

        // Store Order Ids
        Set<Id> orderIds = new Set<Id>();

        // Find Payments changing to Paid
        for (Payment__c newPayment : newPayments) {

            Payment__c oldPayment =
                oldPaymentMap.get(newPayment.Id);

            if (
                newPayment.Payment_Status__c == 'Paid' &&
                oldPayment.Payment_Status__c != 'Paid' &&
                newPayment.Order__c != null
            ) {

                orderIds.add(newPayment.Order__c);
            }
        }

        // Stop if no eligible Orders found
        if (orderIds.isEmpty()) {
            return;
        }

        // Get Orders that are still Draft
        List<Order__c> ordersToUpdate = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Id IN :orderIds
            AND Status__c = 'Draft'
        ];

        // Change Draft to Confirmed
        for (Order__c orderRecord : ordersToUpdate) {

            orderRecord.Status__c = 'Confirmed';
        }

        // Update Orders
        if (!ordersToUpdate.isEmpty()) {
            update ordersToUpdate;
        }
    }
}
