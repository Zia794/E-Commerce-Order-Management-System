
@IsTest
private class RefundTriggerHandlerTest {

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

    // Get test Payment Id
    private static Id getPaymentId() {

        Payment__c payment = [
            SELECT Id
            FROM Payment__c
            LIMIT 1
        ];

        return payment.Id;
    }

    // Create Refund record
    private static Refund__c createRefund(
        Id paymentId,
        Decimal amount,
        String status
    ) {

        Refund__c refund = new Refund__c(
            Payment__c = paymentId,
            Refund_Amount__c = amount,
            Refund_Date__c = Date.today(),
            Refund_Status__c = status,
            Refund_Reason__c = 'Test Refund'
        );

        insert refund;

        return refund;
    }

    // Update only Refund Status
    private static void updateRefundStatus(
        Id refundId,
        String newStatus
    ) {

        Refund__c refundUpdate = new Refund__c(
            Id = refundId,
            Refund_Status__c = newStatus
        );

        update refundUpdate;
    }

    // Update only Refund Reason
    private static void updateRefundReason(
        Id refundId,
        String newReason
    ) {

        Refund__c refundUpdate = new Refund__c(
            Id = refundId,
            Refund_Reason__c = newReason
        );

        update refundUpdate;
    }

    @TestSetup
    static void setupTestData() {

        // Create Account
        Account acc = new Account(
            Name = 'Refund Trigger Test Account'
        );

        insert acc;

        // Create Order
        Order__c orderRecord = new Order__c(
            Customer__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Shipping_Address__c = '123 Test Street'
        );

        insert orderRecord;

        // Create Paid Payment
        Payment__c payment = new Payment__c(
            Order__c = orderRecord.Id,
            Amount__c = 1000,
            Payment_Method__c = getPaymentMethod(),
            Payment_Date__c = Date.today(),
            Payment_Status__c = 'Paid'
        );

        insert payment;
    }

    // Test: Partial Refund keeps Payment Paid
    @IsTest
    static void testPartialRefundKeepsPaymentPaid() {

        Id paymentId = getPaymentId();

        Refund__c refund = createRefund(
            paymentId,
            300,
            'Pending'
        );

        Test.startTest();

        updateRefundStatus(
            refund.Id,
            'Processed'
        );

        Test.stopTest();

        Payment__c payment = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Paid',
            payment.Payment_Status__c,
            'Partial refund should keep Payment Paid.'
        );
    }

    // Test: Multiple Processed Refunds complete Full Refund
    @IsTest
    static void testFullRefundUpdatesPaymentStatus() {

        Id paymentId = getPaymentId();

        // Existing Processed Refund
        createRefund(
            paymentId,
            300,
            'Processed'
        );

        // Create remaining Pending Refund
        Refund__c refund = createRefund(
            paymentId,
            700,
            'Pending'
        );

        Test.startTest();

        // Process remaining refund
        updateRefundStatus(
            refund.Id,
            'Processed'
        );

        Test.stopTest();

        Payment__c payment = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Refunded',
            payment.Payment_Status__c,
            'Full processed refund should update Payment to Refunded.'
        );
    }

    // Test: Failed Refund does not change Payment Status
    @IsTest
    static void testFailedRefundDoesNotChangePaymentStatus() {

        Id paymentId = getPaymentId();

        Refund__c refund = createRefund(
            paymentId,
            1000,
            'Pending'
        );

        Test.startTest();

        updateRefundStatus(
            refund.Id,
            'Failed'
        );

        Test.stopTest();

        Payment__c payment = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Paid',
            payment.Payment_Status__c,
            'Failed refund should not change Payment Status.'
        );
    }

    // Test: Pending Refund does not change Payment Status
    @IsTest
    static void testPendingRefundDoesNotChangePaymentStatus() {

        Id paymentId = getPaymentId();

        Refund__c refund = createRefund(
            paymentId,
            1000,
            'Pending'
        );

        Test.startTest();

        // Update only Refund Reason
        updateRefundReason(
            refund.Id,
            'Waiting for processing'
        );

        Test.stopTest();

        Payment__c payment = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Paid',
            payment.Payment_Status__c,
            'Pending refund should not change Payment Status.'
        );
    }

    // Test: Updating an already Processed Refund
    // should not trigger the logic again
    @IsTest
    static void testAlreadyProcessedRefundDoesNotReprocess() {

        Id paymentId = getPaymentId();

        Refund__c refund = createRefund(
            paymentId,
            1000,
            'Pending'
        );

        // First update: Pending to Processed
        updateRefundStatus(
            refund.Id,
            'Processed'
        );

        Payment__c paymentAfterProcessing = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Refunded',
            paymentAfterProcessing.Payment_Status__c,
            'Full refund should set Payment to Refunded.'
        );

        Test.startTest();

        // Second update: Status remains Processed
        updateRefundReason(
            refund.Id,
            'Processed refund updated'
        );

        Test.stopTest();

        Payment__c paymentAfterSecondUpdate = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Refunded',
            paymentAfterSecondUpdate.Payment_Status__c,
            'Already Processed refund should not change Payment Status again.'
        );
    }

    // Test: Cover the default zero amount branch
    @IsTest
    static void testNoProcessedRefundUsesZeroAmount() {

        Id paymentId = getPaymentId();

        // Create a Pending Refund in the database
        Refund__c refund = createRefund(
            paymentId,
            300,
            'Pending'
        );

        // Simulate Trigger.new with Processed status
        Refund__c newRefund = new Refund__c(
            Id = refund.Id,
            Payment__c = paymentId,
            Refund_Status__c = 'Processed'
        );

        // Simulate Trigger.oldMap with Pending status
        Refund__c oldRefund = new Refund__c(
            Id = refund.Id,
            Payment__c = paymentId,
            Refund_Status__c = 'Pending'
        );

        Map<Id, Refund__c> oldMap =
            new Map<Id, Refund__c>{
                refund.Id => oldRefund
            };

        Test.startTest();

        RefundTriggerHandler.updatePaymentStatus(
            new List<Refund__c>{ newRefund },
            oldMap
        );

        Test.stopTest();

        Payment__c payment = [
            SELECT Payment_Status__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            'Paid',
            payment.Payment_Status__c,
            'No processed refunds should leave Payment Paid.'
        );
    }
}
