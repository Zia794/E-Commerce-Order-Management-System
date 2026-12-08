@IsTest
private class PaymentTriggerHandlerTest {

    @TestSetup
    static void setupTestData() {

        // Create Account
        Account acc = new Account(
            Name = 'Payment Trigger Test Account'
        );
        insert acc;

        // Create Draft Order
        Order__c draftOrder = new Order__c(
            Customer__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Shipping_Address__c = '123 Test Street'
        );

        // Create Processing Order
        Order__c processingOrder = new Order__c(
            Customer__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Processing',
            Shipping_Address__c = '123 Test Street'
        );

        insert new List<Order__c>{
            draftOrder,
            processingOrder
        };
    }

    // Get an active Payment Method
    private static String getPaymentMethod() {

        List<Schema.PicklistEntry> methods =
            Payment__c.Payment_Method__c
                .getDescribe()
                .getPicklistValues();

        for (Schema.PicklistEntry entry : methods) {

            if (entry.isActive()) {
                return entry.getValue();
            }
        }

        return null;
    }

    // Create a Payment for testing
    private static Payment__c createPayment(
        Id orderId,
        String paymentStatus
    ) {

        Payment__c payment = new Payment__c(
            Order__c = orderId,
            Amount__c = 100,
            Payment_Method__c = getPaymentMethod(),
            Payment_Date__c = Date.today(),
            Payment_Status__c = paymentStatus
        );

        insert payment;

        return payment;
    }

    // Test: Paid Payment confirms Draft Order
    @IsTest
    static void testPaidPaymentConfirmsDraftOrder() {

        Order__c draftOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Status__c = 'Draft'
            LIMIT 1
        ];

        Payment__c payment = createPayment(
            draftOrder.Id,
            'Pending'
        );

        // Query Payment again before update
        Payment__c paymentToUpdate = [
            SELECT Id, Payment_Status__c
            FROM Payment__c
            WHERE Id = :payment.Id
        ];

        Test.startTest();

        paymentToUpdate.Payment_Status__c = 'Paid';
        update paymentToUpdate;

        Test.stopTest();

        // Verify Order status
        Order__c updatedOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Id = :draftOrder.Id
        ];

        System.assertEquals(
            'Confirmed',
            updatedOrder.Status__c,
            'Paid Payment should confirm a Draft Order.'
        );
    }

    // Test: Processing Order remains unchanged
    @IsTest
    static void testProcessingOrderStatusUnchanged() {

        Order__c processingOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Status__c = 'Processing'
            LIMIT 1
        ];

        Payment__c payment = createPayment(
            processingOrder.Id,
            'Pending'
        );

        // Query Payment again before update
        Payment__c paymentToUpdate = [
            SELECT Id, Payment_Status__c
            FROM Payment__c
            WHERE Id = :payment.Id
        ];

        Test.startTest();

        paymentToUpdate.Payment_Status__c = 'Paid';
        update paymentToUpdate;

        Test.stopTest();

        // Verify Order status
        Order__c updatedOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Id = :processingOrder.Id
        ];

        System.assertEquals(
            'Processing',
            updatedOrder.Status__c,
            'Processing Order status should not change.'
        );
    }

    // Test: Already Paid Payment does not change Order
    @IsTest
    static void testAlreadyPaidPaymentDoesNotChangeOrder() {

        Order__c draftOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Status__c = 'Draft'
            LIMIT 1
        ];

        Payment__c payment = createPayment(
            draftOrder.Id,
            'Paid'
        );

        // Query only the field being updated
        Payment__c paymentToUpdate = [
            SELECT Id, Transaction_Reference__c
            FROM Payment__c
            WHERE Id = :payment.Id
        ];

        Test.startTest();

        paymentToUpdate.Transaction_Reference__c =
            'UPDATED-REFERENCE';

        update paymentToUpdate;

        Test.stopTest();

        // Verify Order status
        Order__c updatedOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Id = :draftOrder.Id
        ];

        System.assertEquals(
            'Draft',
            updatedOrder.Status__c,
            'Already Paid Payment should not confirm the Order again.'
        );
    }
}