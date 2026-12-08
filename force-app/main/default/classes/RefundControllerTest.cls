
@IsTest
private class RefundControllerTest {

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

    // Create an existing Refund record
    private static Refund__c createExistingRefund(
        Id paymentId,
        Decimal amount,
        String status
    ) {

        Refund__c refund = new Refund__c(
            Payment__c = paymentId,
            Refund_Amount__c = amount,
            Refund_Date__c = Date.today(),
            Refund_Status__c = status
        );

        insert refund;

        return refund;
    }

    // Call RefundController
    private static Id callRefund(
        Id paymentId,
        Decimal amount
    ) {

        return RefundController.createRefund(
            paymentId,
            amount,
            Date.today(),
            'Test Refund',
            'TEST-REF-001'
        );
    }

    @TestSetup
    static void setupTestData() {

        // Create Account
        Account acc = new Account(
            Name = 'Refund Test Account'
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

    // Test: Partial Refund
    @IsTest
    static void testPartialRefund() {

        Id paymentId = getPaymentId();

        Test.startTest();

        Id refundId = callRefund(
            paymentId,
            300
        );

        Test.stopTest();

        Refund__c refund = [
            SELECT Id, Refund_Amount__c,
                   Refund_Status__c
            FROM Refund__c
            WHERE Id = :refundId
        ];

        System.assertEquals(
            300,
            refund.Refund_Amount__c,
            'Partial refund amount should be 300.'
        );

        System.assertEquals(
            'Pending',
            refund.Refund_Status__c,
            'New refund should be Pending.'
        );
    }

    // Test: Full Refund
    @IsTest
    static void testFullRefund() {

        Id paymentId = getPaymentId();

        Test.startTest();

        Id refundId = callRefund(
            paymentId,
            1000
        );

        Test.stopTest();

        Refund__c refund = [
            SELECT Id, Refund_Amount__c
            FROM Refund__c
            WHERE Id = :refundId
        ];

        System.assertEquals(
            1000,
            refund.Refund_Amount__c,
            'Full refund should equal the Payment amount.'
        );
    }

    // Test: Refund exceeds original Payment
    @IsTest
    static void testRefundExceedsPaymentAmount() {

        Id paymentId = getPaymentId();

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            callRefund(
                paymentId,
                1001
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Refund exceeding Payment amount should be rejected.'
        );
    }

    // Test: Pending refunds reserve amount
    @IsTest
    static void testPendingRefundReservesAmount() {

        Id paymentId = getPaymentId();

        // Existing Pending Refund
        createExistingRefund(
            paymentId,
            700,
            'Pending'
        );

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            // Remaining amount is only 300
            callRefund(
                paymentId,
                400
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Refund exceeding remaining amount should be rejected.'
        );
    }

    // Test: Failed refunds do not reserve amount
    @IsTest
    static void testFailedRefundDoesNotReserveAmount() {

        Id paymentId = getPaymentId();

        // Existing Failed Refund
        createExistingRefund(
            paymentId,
            900,
            'Failed'
        );

        Test.startTest();

        Id refundId = callRefund(
            paymentId,
            1000
        );

        Test.stopTest();

        Refund__c refund = [
            SELECT Id, Refund_Amount__c,
                   Refund_Status__c
            FROM Refund__c
            WHERE Id = :refundId
        ];

        System.assertEquals(
            1000,
            refund.Refund_Amount__c,
            'Failed refund should not reduce refundable balance.'
        );

        System.assertEquals(
            'Pending',
            refund.Refund_Status__c
        );
    }

    // NEW TEST 1: Null Payment Id
    @IsTest
    static void testNullPaymentId() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            RefundController.createRefund(
                null,
                100,
                Date.today(),
                'Test Refund',
                'REF-TEST'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Null Payment Id should be rejected.'
        );
    }

    // NEW TEST 2: Invalid Payment Id
    @IsTest
    static void testInvalidPaymentId() {

        Account acc = [
            SELECT Id
            FROM Account
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            RefundController.createRefund(
                acc.Id,
                100,
                Date.today(),
                'Test Refund',
                'REF-TEST'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Account Id should not be accepted as Payment Id.'
        );
    }

    // NEW TEST 3: Zero Refund Amount
    @IsTest
    static void testZeroRefundAmount() {

        Id paymentId = getPaymentId();

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            RefundController.createRefund(
                paymentId,
                0,
                Date.today(),
                'Test Refund',
                'REF-TEST'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Zero Refund Amount should be rejected.'
        );
    }

    // NEW TEST 4: Payment Does Not Exist
    @IsTest
    static void testPaymentDoesNotExist() {

        Payment__c payment = [
            SELECT Id
            FROM Payment__c
            LIMIT 1
        ];

        Id deletedPaymentId = payment.Id;

        delete payment;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            RefundController.createRefund(
                deletedPaymentId,
                100,
                Date.today(),
                'Test Refund',
                'REF-TEST'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Deleted Payment should not be accepted.'
        );
    }

    // NEW TEST 5: Unpaid Payment Cannot Be Refunded
    @IsTest
    static void testUnpaidPaymentCannotBeRefunded() {

        Payment__c payment = [
            SELECT Id, Payment_Status__c
            FROM Payment__c
            LIMIT 1
        ];

        payment.Payment_Status__c = 'Pending';

        update payment;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            RefundController.createRefund(
                payment.Id,
                100,
                Date.today(),
                'Test Refund',
                'REF-TEST'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Pending Payment should not be refunded.'
        );
    }
}
