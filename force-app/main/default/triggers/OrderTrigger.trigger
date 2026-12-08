trigger OrderTrigger on Order__c (after update) {

    if (Trigger.isAfter && Trigger.isUpdate) {
        OrderTriggerHandler.restoreStock(
            Trigger.new,
            Trigger.oldMap
        );
    }

}