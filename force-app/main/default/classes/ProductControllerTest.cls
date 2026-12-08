
@IsTest
private class ProductControllerTest {

    // Create test data once for this test class
    @TestSetup
    static void createTestProducts() {

        List<Product__c> products = new List<Product__c>();

        // Active product with stock
        products.add(new Product__c(
            Name = 'Active Laptop',
            Product_Code__c = 'TEST-ACT-001',
            Category__c = 'Electronics',
            Price__c = 800,
            Stock_Quantity__c = 5,
            Is_Active__c = true
        ));

        // Active product with zero stock
        products.add(new Product__c(
            Name = 'Out of Stock Mouse',
            Product_Code__c = 'TEST-ACT-002',
            Category__c = 'Electronics',
            Price__c = 20,
            Stock_Quantity__c = 0,
            Is_Active__c = true
        ));

        // Inactive product with stock
        products.add(new Product__c(
            Name = 'Inactive Keyboard',
            Product_Code__c = 'TEST-INACT-001',
            Category__c = 'Electronics',
            Price__c = 50,
            Stock_Quantity__c = 10,
            Is_Active__c = false
        ));

        insert products;
    }

    // Test getActiveProducts()
    @IsTest
    static void testGetActiveProducts() {

        Test.startTest();

        List<Product__c> products =
            ProductController.getActiveProducts();

        Test.stopTest();

        System.assertEquals(
            2,
            products.size(),
            'Two active products should be returned'
        );

        Set<String> productCodes = new Set<String>();

        for (Product__c product : products) {
            productCodes.add(product.Product_Code__c);
        }

        System.assert(
            productCodes.contains('TEST-ACT-001'),
            'Active Laptop should be returned'
        );

        System.assert(
            productCodes.contains('TEST-ACT-002'),
            'Active product with zero stock should also be returned'
        );

        System.assert(
            !productCodes.contains('TEST-INACT-001'),
            'Inactive product should not be returned'
        );
    }

    // Test getAvailableProducts()
    @IsTest
    static void testGetAvailableProducts() {

        Test.startTest();

        List<Product__c> products =
            ProductController.getAvailableProducts();

        Test.stopTest();

        System.assertEquals(
            1,
            products.size(),
            'Only one active product with stock should be returned'
        );

        System.assertEquals(
            'TEST-ACT-001',
            products[0].Product_Code__c,
            'Only the active product with available stock should be returned'
        );
    }
}
