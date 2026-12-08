
@IsTest
private class PaymentControllerTest {

    @TestSetup
    static void setupTestData() {

        // Create Account
        Account acc = new Account(
            Name = 'Test Customer'
        );
        insert acc;

        // Get an active Order Status picklist value
        List<Schema.PicklistEntry> statusValues =
            Order__c.Status__c
                .getDescribe()
                .getPicklistValues();

        String orderStatus;

        for (Schema.PicklistEntry entry : statusValues) {
            if (entry.isActive()) {
                orderStatus = entry.getValue();
                break;
            }
        }

        // Create Order
        Order__c testOrder = new Order__c(
            Customer__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = orderStatus
        );

        insert testOrder;
    }

    // Get an active Payment Method value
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

    // Test successful Payment creation
    @IsTest
    static void testPaymentCreatedSuccessfully() {

        Order__c testOrder = [
            SELECT Id
            FROM Order__c
            LIMIT 1
        ];

        Test.startTest();

        Id paymentId = PaymentController.createPayment(
            testOrder.Id,
            100,
            getPaymentMethod(),
            Date.today(),
            'TEST-TRANSACTION-001'
        );

        Test.stopTest();

        // Verify Payment record
        Payment__c createdPayment = [
            SELECT Id, Order__c, Amount__c,
                   Payment_Status__c,
                   Payment_Date__c,
                   Transaction_Reference__c
            FROM Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(
            testOrder.Id,
            createdPayment.Order__c
        );

        System.assertEquals(
            100,
            createdPayment.Amount__c
        );

        System.assertEquals(
            'Pending',
            createdPayment.Payment_Status__c
        );

        System.assertEquals(
            Date.today(),
            createdPayment.Payment_Date__c
        );

        System.assertEquals(
            'TEST-TRANSACTION-001',
            createdPayment.Transaction_Reference__c
        );
    }

    // Test invalid payment amount
    @IsTest
    static void testInvalidPaymentAmount() {

        Order__c testOrder = [
            SELECT Id
            FROM Order__c
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            PaymentController.createPayment(
                testOrder.Id,
                0,
                getPaymentMethod(),
                Date.today(),
                null
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Invalid amount should be rejected.'
        );
    }

    // Test invalid Payment Method
    @IsTest
    static void testInvalidPaymentMethod() {

        Order__c testOrder = [
            SELECT Id
            FROM Order__c
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            PaymentController.createPayment(
                testOrder.Id,
                100,
                'Invalid Method',
                Date.today(),
                null
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Invalid Payment Method should be rejected.'
        );
    }

    // Test missing Order Id
    @IsTest
    static void testMissingOrderId() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            PaymentController.createPayment(
                null,
                100,
                getPaymentMethod(),
                Date.today(),
                null
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Missing Order Id should be rejected.'
        );
    }
}
