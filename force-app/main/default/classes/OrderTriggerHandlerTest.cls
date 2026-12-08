
@IsTest
private class OrderTriggerHandlerTest {

    @IsTest
    static void testRestoreStockWhenOrderCancelled() {

        // 1. Create Account
        Account acc = new Account(
            Name = 'Test Customer'
        );
        insert acc;

        // 2. Create Contact
        Contact con = new Contact(
            LastName = 'Test Contact',
            AccountId = acc.Id
        );
        insert con;

        // 3. Create Product
        Product__c product = new Product__c(
            Name = 'Test Product',
            Product_Code__c = 'TEST-001',
            Category__c = 'Electronics',
            Price__c = 100,
            Stock_Quantity__c = 10,
            Is_Active__c = true
        );
        insert product;

        // 4. Create Order
        Order__c ord = new Order__c(
            Customer__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Draft',
            Order_Date__c = Date.today()
        );
        insert ord;

        // 5. Create Order Item
        Order_Item__c item = new Order_Item__c(
            Order__c = ord.Id,
            Product__c = product.Id,
            Quantity__c = 2
        );
        insert item;

        // 6. Simulate stock reduction
        product.Stock_Quantity__c = 8;
        update product;

        Test.startTest();

        // 7. Cancel the Order
        ord.Status__c = 'Cancelled';
        update ord;

        Test.stopTest();

        // 8. Verify stock restored
        Product__c updatedProduct = [
            SELECT Stock_Quantity__c
            FROM Product__c
            WHERE Id = :product.Id
        ];

        System.assertEquals(
            10,
            updatedProduct.Stock_Quantity__c,
            'Stock should be restored when Order is cancelled.'
        );
    }


    @IsTest
    static void testStockNotRestoredTwice() {

        // 1. Create Account
        Account acc = new Account(
            Name = 'Test Customer 2'
        );
        insert acc;

        // 2. Create Contact
        Contact con = new Contact(
            LastName = 'Test Contact 2',
            AccountId = acc.Id
        );
        insert con;

        // 3. Create Product
        Product__c product = new Product__c(
            Name = 'Test Product 2',
            Product_Code__c = 'TEST-002',
            Category__c = 'Electronics',
            Price__c = 100,
            Stock_Quantity__c = 10,
            Is_Active__c = true
        );
        insert product;

        // 4. Create Order
        Order__c ord = new Order__c(
            Customer__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Draft',
            Order_Date__c = Date.today()
        );
        insert ord;

        // 5. Create Order Item
        Order_Item__c item = new Order_Item__c(
            Order__c = ord.Id,
            Product__c = product.Id,
            Quantity__c = 2
        );
        insert item;

        // 6. Simulate stock reduction
        product.Stock_Quantity__c = 8;
        update product;

        Test.startTest();

        // 7. Cancel the Order
        ord.Status__c = 'Cancelled';
        update ord;

        // 8. Update the already-cancelled Order again
        ord.Order_Date__c = Date.today();
        update ord;

        Test.stopTest();

        // 9. Verify stock was not restored twice
        Product__c updatedProduct = [
            SELECT Stock_Quantity__c
            FROM Product__c
            WHERE Id = :product.Id
        ];

        System.assertEquals(
            10,
            updatedProduct.Stock_Quantity__c,
            'Stock should not be restored twice.'
        );
    }


    @IsTest
    static void testRestoreStockForMultipleOrders() {

        // 1. Create Account
        Account acc = new Account(
            Name = 'Bulk Test Customer'
        );
        insert acc;

        // 2. Create Contact
        Contact con = new Contact(
            LastName = 'Bulk Test Contact',
            AccountId = acc.Id
        );
        insert con;

        // 3. Create Products
        Product__c product1 = new Product__c(
            Name = 'Bulk Product 1',
            Product_Code__c = 'BULK-001',
            Category__c = 'Electronics',
            Price__c = 100,
            Stock_Quantity__c = 10,
            Is_Active__c = true
        );

        Product__c product2 = new Product__c(
            Name = 'Bulk Product 2',
            Product_Code__c = 'BULK-002',
            Category__c = 'Electronics',
            Price__c = 200,
            Stock_Quantity__c = 20,
            Is_Active__c = true
        );

        insert new List<Product__c>{
            product1,
            product2
        };

        // 4. Create Orders
        Order__c order1 = new Order__c(
            Customer__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Draft',
            Order_Date__c = Date.today()
        );

        Order__c order2 = new Order__c(
            Customer__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Draft',
            Order_Date__c = Date.today()
        );

        insert new List<Order__c>{
            order1,
            order2
        };

        // 5. Create Order Items
        Order_Item__c item1 = new Order_Item__c(
            Order__c = order1.Id,
            Product__c = product1.Id,
            Quantity__c = 2
        );

        Order_Item__c item2 = new Order_Item__c(
            Order__c = order2.Id,
            Product__c = product2.Id,
            Quantity__c = 3
        );

        // Same Product 1 in another Order Item
        Order_Item__c item3 = new Order_Item__c(
            Order__c = order2.Id,
            Product__c = product1.Id,
            Quantity__c = 1
        );

        insert new List<Order_Item__c>{
            item1,
            item2,
            item3
        };

        // 6. Simulate stock reduction
        // Product 1: 10 - 2 - 1 = 7
        // Product 2: 20 - 3 = 17
        product1.Stock_Quantity__c = 7;
        product2.Stock_Quantity__c = 17;

        update new List<Product__c>{
            product1,
            product2
        };

        Test.startTest();

        // 7. Cancel both Orders together
        order1.Status__c = 'Cancelled';
        order2.Status__c = 'Cancelled';

        update new List<Order__c>{
            order1,
            order2
        };

        Test.stopTest();

        // 8. Verify stock restoration
        Map<Id, Product__c> updatedProducts =
            new Map<Id, Product__c>(
                [
                    SELECT Id, Stock_Quantity__c
                    FROM Product__c
                    WHERE Id IN :new Set<Id>{
                        product1.Id,
                        product2.Id
                    }
                ]
            );

        System.assertEquals(
            10,
            updatedProducts.get(product1.Id).Stock_Quantity__c,
            'Product 1 stock should be restored correctly.'
        );

        System.assertEquals(
            20,
            updatedProducts.get(product2.Id).Stock_Quantity__c,
            'Product 2 stock should be restored correctly.'
        );
    }
}
