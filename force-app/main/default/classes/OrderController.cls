
public with sharing class OrderController {

    @AuraEnabled(cacheable=true)
    public static List<Account> getAccounts() {
        List<Account> accounts = [
            SELECT Id, Name
            FROM Account
            ORDER BY Name
        ];

        return accounts;
    }

@AuraEnabled(cacheable=true)
public static List<Contact> getContacts(Id accountId) {

    if (accountId == null) {
        return new List<Contact>();
    }

    List<Contact> contacts = [
        SELECT Id, Name, Email, Phone
        FROM Contact
        WHERE AccountId = :accountId
        ORDER BY Name
    ];

    return contacts;
}

@AuraEnabled
public static Id createOrder(
    Id accountId,
    Id contactId,
    List<CartItemInput> cartItems
) {
    if (accountId == null) {
        throw new AuraHandledException('Please select a customer.');
    }

    if (cartItems == null || cartItems.isEmpty()) {
        throw new AuraHandledException('Please add products to the cart.');
    }

    // Validate Contact belongs to selected Account
    if (contactId != null) {
        List<Contact> contactRecords = [
            SELECT Id
            FROM Contact
            WHERE Id = :contactId
            AND AccountId = :accountId
            LIMIT 1
        ];

        if (contactRecords.isEmpty()) {
            throw new AuraHandledException(
                'Selected contact does not belong to this customer.'
            );
        }
    }

    // Collect product IDs and quantities
    Map<Id, Integer> quantityByProduct = new Map<Id, Integer>();

    for (CartItemInput item : cartItems) {
        if (item.productId == null || item.quantity == null || item.quantity < 1) {
            throw new AuraHandledException('Invalid product or quantity.');
        }

        Integer currentQuantity = quantityByProduct.containsKey(item.productId)
            ? quantityByProduct.get(item.productId)
            : 0;

        quantityByProduct.put(
            item.productId,
            currentQuantity + item.quantity
        );
    }

    // Lock product records to prevent conflicting stock updates
    List<Product__c> products = [
        SELECT Id, Name, Price__c, Stock_Quantity__c, Is_Active__c
        FROM Product__c
        WHERE Id IN :quantityByProduct.keySet()
        FOR UPDATE
    ];

    Map<Id, Product__c> productMap = new Map<Id, Product__c>(products);

    if (productMap.size() != quantityByProduct.size()) {
        throw new AuraHandledException('One or more products were not found.');
    }

    Decimal orderTotal = 0;

    // Validate stock and calculate total using Salesforce prices
    for (Id productId : quantityByProduct.keySet()) {
        Product__c product = productMap.get(productId);
        Integer requestedQuantity = quantityByProduct.get(productId);

        if (!product.Is_Active__c) {
            throw new AuraHandledException(
                product.Name + ' is no longer active.'
            );
        }

        if (product.Stock_Quantity__c < requestedQuantity) {
            throw new AuraHandledException(
                'Insufficient stock for ' + product.Name
            );
        }

       

        orderTotal += product.Price__c * requestedQuantity;
    }

    // Create Order
    Order__c newOrder = new Order__c(
        Customer__c = accountId,
        Contact__c = contactId,
        Total_Amount__c = orderTotal
    );

    insert newOrder;

    // Create Order Items and update stock
    List<Order_Item__c> orderItems = new List<Order_Item__c>();
    List<Product__c> productsToUpdate = new List<Product__c>();

    for (Id productId : quantityByProduct.keySet()) {
        Product__c product = productMap.get(productId);
        Integer requestedQuantity = quantityByProduct.get(productId);

        Decimal unitPrice = product.Price__c;
        Decimal subtotal = unitPrice * requestedQuantity;

        orderItems.add(new Order_Item__c(
            Order__c = newOrder.Id,
            Product__c = productId,
            Quantity__c = requestedQuantity,
            Unit_Price__c = unitPrice,
            Subtotal__c = subtotal
        ));

        product.Stock_Quantity__c -= requestedQuantity;
        productsToUpdate.add(product);
    }

    insert orderItems;
    update productsToUpdate;

    return newOrder.Id;
}

// Cart item data received from LWC
public class CartItemInput {
    @AuraEnabled
    public Id productId { get; set; }

    @AuraEnabled
    public Integer quantity { get; set; }
}


}
