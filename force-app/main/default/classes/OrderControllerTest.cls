@IsTest
private class OrderControllerTest {

  @IsTest
  static void testCreateOrderSuccessfully() {

    // 1. Create test Account
    Account testAccount = new Account(
        Name = 'Test Customer'
    );
    insert testAccount;

    // 2. Create test Contact
    Contact testContact = new Contact(
        LastName = 'Test Contact',
        AccountId = testAccount.Id
    );
    insert testContact;

    // 3. Create test Product
    Product__c testProduct = new Product__c(
        Name = 'Test Laptop',
        Product_Code__c = 'TEST-LAP-001',
        Category__c = 'Electronics',
        Price__c = 800,
        Stock_Quantity__c = 10,
        Is_Active__c = true
    );
    insert testProduct;

    // 4. Prepare cart item
    OrderController.CartItemInput cartItem =
        new OrderController.CartItemInput();

    cartItem.productId = testProduct.Id;
    cartItem.quantity = 2;

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    cartItems.add(cartItem);

    // 5. Execute the method being tested
    Test.startTest();

    Id createdOrderId = OrderController.createOrder(
        testAccount.Id,
        testContact.Id,
        cartItems
    );

    Test.stopTest();

    // 6. Verify Order
    Order__c createdOrder = [
        SELECT Id, Customer__c, Contact__c, Total_Amount__c
        FROM Order__c
        WHERE Id = :createdOrderId
    ];

    System.assertEquals(
        testAccount.Id,
        createdOrder.Customer__c,
        'Order should belong to the selected Account'
    );

    System.assertEquals(
        testContact.Id,
        createdOrder.Contact__c,
        'Order should have the selected Contact'
    );

    System.assertEquals(
        1600,
        createdOrder.Total_Amount__c,
        'Order total should be 1600'
    );

    // 7. Verify Order Item
    Order_Item__c createdItem = [
        SELECT Id, Product__c, Quantity__c,
                Unit_Price__c, Subtotal__c
        FROM Order_Item__c
        WHERE Order__c = :createdOrderId
    ];

    System.assertEquals(
        testProduct.Id,
        createdItem.Product__c
    );

    System.assertEquals(
        2,
        createdItem.Quantity__c
    );

    System.assertEquals(
        800,
        createdItem.Unit_Price__c
    );

    System.assertEquals(
        1600,
        createdItem.Subtotal__c
    );

    // 8. Verify stock reduction
    Product__c updatedProduct = [
        SELECT Stock_Quantity__c
        FROM Product__c
        WHERE Id = :testProduct.Id
    ];

    System.assertEquals(
        8,
        updatedProduct.Stock_Quantity__c,
        'Stock should decrease from 10 to 8'
    );
  }

@IsTest
static void testCreateOrderInsufficientStock() {

  // 1. Create test Account
  Account testAccount = new Account(
      Name = 'Insufficient Stock Customer'
  );
  insert testAccount;

  // 2. Create Product with stock = 5
  Product__c testProduct = new Product__c(
      Name = 'Limited Stock Laptop',
      Product_Code__c = 'TEST-LAP-002',
      Category__c = 'Electronics',
      Price__c = 800,
      Stock_Quantity__c = 5,
      Is_Active__c = true
  );
  insert testProduct;

  // 3. Prepare cart with quantity = 6
  OrderController.CartItemInput cartItem =
      new OrderController.CartItemInput();

  cartItem.productId = testProduct.Id;
  cartItem.quantity = 6;

  List<OrderController.CartItemInput> cartItems =
      new List<OrderController.CartItemInput>();

  cartItems.add(cartItem);

  // 4. Try to create an invalid order
  Boolean exceptionThrown = false;

  Test.startTest();

  try {
      OrderController.createOrder(
          testAccount.Id,
          null,
          cartItems
      );
  } catch (Exception e) {
      exceptionThrown = true;
  }

  Test.stopTest();

  // 5. Verify that an exception was thrown
  System.assert(
      exceptionThrown,
      'Order should not be created when quantity exceeds stock'
  );

  // 6. Verify that no Order was created
  Integer orderCount = [
      SELECT COUNT()
      FROM Order__c
      WHERE Customer__c = :testAccount.Id
  ];

  System.assertEquals(
      0,
      orderCount,
      'No Order should be created'
  );

  // 7. Verify that stock remains unchanged
  Product__c updatedProduct = [
      SELECT Stock_Quantity__c
      FROM Product__c
      WHERE Id = :testProduct.Id
  ];

  System.assertEquals(
      5,
      updatedProduct.Stock_Quantity__c,
      'Stock should remain 5'
  );
}

@IsTest
static void testCreateOrderWithEmptyCart() {

  // 1. Create test Account
  Account testAccount = new Account(
      Name = 'Empty Cart Customer'
  );
  insert testAccount;

  // 2. Create an empty cart
  List<OrderController.CartItemInput> cartItems =
      new List<OrderController.CartItemInput>();

  // 3. Attempt to create an order
  Boolean exceptionThrown = false;

  Test.startTest();

  try {
      OrderController.createOrder(
          testAccount.Id,
          null,
          cartItems
      );
  } catch (Exception e) {
      exceptionThrown = true;
  }

  Test.stopTest();

  // 4. Verify that the request was rejected
  System.assert(
      exceptionThrown,
      'Order creation should fail when the cart is empty'
  );

  // 5. Verify that no Order was created
  Integer orderCount = [
      SELECT COUNT()
      FROM Order__c
      WHERE Customer__c = :testAccount.Id
  ];

  System.assertEquals(
      0,
      orderCount,
      'No Order should be created for an empty cart'
  );
}

@IsTest
static void testCreateOrderWithContactFromDifferentAccount() {

    // 1. Create Account A
    Account accountA = new Account(
        Name = 'ABC Company'
    );
    insert accountA;

    // 2. Create Account B
    Account accountB = new Account(
        Name = 'XYZ Company'
    );
    insert accountB;

    // 3. Create Contact under Account B
    Contact testContact = new Contact(
        LastName = 'Ahmed',
        AccountId = accountB.Id
    );
    insert testContact;

    // 4. Create Product
    Product__c testProduct = new Product__c(
        Name = 'Test Laptop',
        Product_Code__c = 'TEST-LAP-004',
        Category__c = 'Electronics',
        Price__c = 800,
        Stock_Quantity__c = 10,
        Is_Active__c = true
    );
    insert testProduct;

    // 5. Prepare cart
    OrderController.CartItemInput cartItem =
        new OrderController.CartItemInput();

    cartItem.productId = testProduct.Id;
    cartItem.quantity = 1;

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    cartItems.add(cartItem);

    // 6. Try to create Order for Account A
    //    using Contact from Account B
    Boolean exceptionThrown = false;

    Test.startTest();

    try {
        OrderController.createOrder(
            accountA.Id,
            testContact.Id,
            cartItems
        );
    } catch (Exception e) {
        exceptionThrown = true;
    }

    Test.stopTest();

    // 7. Verify request was rejected
    System.assert(
        exceptionThrown,
        'Order should be rejected when Contact belongs to another Account'
    );

    // 8. Verify no Order was created
    Integer orderCount = [
        SELECT COUNT()
        FROM Order__c
        WHERE Customer__c = :accountA.Id
    ];

    System.assertEquals(
        0,
        orderCount,
        'No Order should be created for an invalid Contact'
    );

    // 9. Verify product stock remains unchanged
    Product__c updatedProduct = [
        SELECT Stock_Quantity__c
        FROM Product__c
        WHERE Id = :testProduct.Id
    ];

    System.assertEquals(
        10,
        updatedProduct.Stock_Quantity__c,
        'Stock should remain unchanged'
    );
}

@IsTest
static void testGetAccounts() {

    Account testAccount = new Account(
        Name = 'Coverage Test Account'
    );
    insert testAccount;

    Test.startTest();

    List<Account> accounts = OrderController.getAccounts();

    Test.stopTest();

    System.assert(
        accounts.size() > 0,
        'Accounts list should not be empty'
    );

    System.assertEquals(
        true,
        accounts[0].Id != null,
        'Account should have an Id'
    );
}


@IsTest
static void testGetContactsWithNullAccountId() {

    Test.startTest();

    List<Contact> contacts =
        OrderController.getContacts(null);

    Test.stopTest();

    System.assertEquals(
        0,
        contacts.size(),
        'No Contacts should be returned when Account Id is null'
    );
}

@IsTest
static void testGetContactsWithValidAccount() {

    Account testAccount = new Account(
        Name = 'Contact Test Account'
    );
    insert testAccount;

    Contact testContact = new Contact(
        LastName = 'Test Contact',
        AccountId = testAccount.Id
    );
    insert testContact;

    Test.startTest();

    List<Contact> contacts =
        OrderController.getContacts(testAccount.Id);

    Test.stopTest();

    System.assertEquals(
        1,
        contacts.size(),
        'One Contact should be returned'
    );

    System.assertEquals(
        testContact.Id,
        contacts[0].Id,
        'The correct Contact should be returned'
    );
}
@IsTest
static void testCreateOrderWithoutAccount() {

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    Boolean exceptionThrown = false;

    Test.startTest();

    try {
        OrderController.createOrder(
            null,
            null,
            cartItems
        );
    } catch (Exception e) {
        exceptionThrown = true;
    }

    Test.stopTest();

    System.assert(
        exceptionThrown,
        'Order should not be created without an Account'
    );
}
@IsTest
static void testCreateOrderWithInvalidQuantity() {

    Account testAccount = new Account(
        Name = 'Invalid Quantity Customer'
    );
    insert testAccount;

    Product__c testProduct = new Product__c(
        Name = 'Invalid Quantity Product',
        Product_Code__c = 'TEST-INVALID-QTY',
        Category__c = 'Electronics',
        Price__c = 500,
        Stock_Quantity__c = 10,
        Is_Active__c = true
    );
    insert testProduct;

    OrderController.CartItemInput cartItem =
        new OrderController.CartItemInput();

    cartItem.productId = testProduct.Id;
    cartItem.quantity = 0;

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    cartItems.add(cartItem);

    Boolean exceptionThrown = false;

    Test.startTest();

    try {
        OrderController.createOrder(
            testAccount.Id,
            null,
            cartItems
        );
    } catch (Exception e) {
        exceptionThrown = true;
    }

    Test.stopTest();

    System.assert(
        exceptionThrown,
        'Order should reject quantity zero'
    );
}
@IsTest
static void testDuplicateProductInCart() {

    Account testAccount = new Account(
        Name = 'Duplicate Product Customer'
    );
    insert testAccount;

    Product__c testProduct = new Product__c(
        Name = 'Duplicate Cart Product',
        Product_Code__c = 'TEST-DUPLICATE',
        Category__c = 'Electronics',
        Price__c = 100,
        Stock_Quantity__c = 10,
        Is_Active__c = true
    );
    insert testProduct;

    OrderController.CartItemInput item1 =
        new OrderController.CartItemInput();

    item1.productId = testProduct.Id;
    item1.quantity = 2;

    OrderController.CartItemInput item2 =
        new OrderController.CartItemInput();

    item2.productId = testProduct.Id;
    item2.quantity = 3;

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    cartItems.add(item1);
    cartItems.add(item2);

    Test.startTest();

    Id createdOrderId = OrderController.createOrder(
        testAccount.Id,
        null,
        cartItems
    );

    Test.stopTest();

    Order_Item__c createdItem = [
        SELECT Quantity__c, Subtotal__c
        FROM Order_Item__c
        WHERE Order__c = :createdOrderId
        LIMIT 1
    ];

    System.assertEquals(
        5,
        createdItem.Quantity__c,
        'Duplicate product quantities should be combined'
    );

    System.assertEquals(
        500,
        createdItem.Subtotal__c,
        'Subtotal should be calculated using combined quantity'
    );
}
@IsTest
static void testCreateOrderWithInactiveProduct() {

    Account testAccount = new Account(
        Name = 'Inactive Product Customer'
    );
    insert testAccount;

    Product__c testProduct = new Product__c(
        Name = 'Inactive Product',
        Product_Code__c = 'TEST-INACTIVE',
        Category__c = 'Electronics',
        Price__c = 500,
        Stock_Quantity__c = 10,
        Is_Active__c = false
    );
    insert testProduct;

    OrderController.CartItemInput cartItem =
        new OrderController.CartItemInput();

    cartItem.productId = testProduct.Id;
    cartItem.quantity = 1;

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    cartItems.add(cartItem);

    Boolean exceptionThrown = false;

    Test.startTest();

    try {
        OrderController.createOrder(
            testAccount.Id,
            null,
            cartItems
        );
    } catch (Exception e) {
        exceptionThrown = true;
    }

    Test.stopTest();

    System.assert(
        exceptionThrown,
        'Order should not be created for an inactive product'
    );
}
@IsTest
static void testCreateOrderWithMissingProduct() {

    Account testAccount = new Account(
        Name = 'Missing Product Customer'
    );
    insert testAccount;

    Product__c testProduct = new Product__c(
        Name = 'Deleted Product',
        Product_Code__c = 'TEST-DELETED',
        Category__c = 'Electronics',
        Price__c = 500,
        Stock_Quantity__c = 10,
        Is_Active__c = true
    );
    insert testProduct;

    Id deletedProductId = testProduct.Id;

    delete testProduct;

    OrderController.CartItemInput cartItem =
        new OrderController.CartItemInput();

    cartItem.productId = deletedProductId;
    cartItem.quantity = 1;

    List<OrderController.CartItemInput> cartItems =
        new List<OrderController.CartItemInput>();

    cartItems.add(cartItem);

    Boolean exceptionThrown = false;

    Test.startTest();

    try {
        OrderController.createOrder(
            testAccount.Id,
            null,
            cartItems
        );
    } catch (Exception e) {
        exceptionThrown = true;
    }

    Test.stopTest();

    System.assert(
        exceptionThrown,
        'Order should reject a product that does not exist'
    );
}

}
