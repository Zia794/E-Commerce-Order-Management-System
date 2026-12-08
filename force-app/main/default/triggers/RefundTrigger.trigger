
trigger RefundTrigger on Refund__c (after update) {

    if (Trigger.isAfter && Trigger.isUpdate) {

        RefundTriggerHandler.updatePaymentStatus(
            Trigger.new,
            Trigger.oldMap
        );

    }
}
