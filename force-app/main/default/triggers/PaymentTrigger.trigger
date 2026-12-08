trigger PaymentTrigger on Payment__c (after update) {

    if (Trigger.isAfter && Trigger.isUpdate) {

        PaymentTriggerHandler.updateOrderStatus(
            Trigger.new,
            Trigger.oldMap
        );
    }
}
