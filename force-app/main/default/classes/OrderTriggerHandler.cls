public with sharing class OrderTriggerHandler {

  public static void restoreStock(
      List<Order__c> newOrders,
      Map<Id, Order__c> oldMap
  ) {

      Set<Id> cancelledOrderIds = new Set<Id>();

      for (Order__c newOrder : newOrders) {

          Order__c oldOrder = oldMap.get(newOrder.Id);

          if (
              newOrder.Status__c == 'Cancelled' &&
              oldOrder.Status__c != 'Cancelled'
          ) {
              cancelledOrderIds.add(newOrder.Id);
          }
      }

      if (cancelledOrderIds.isEmpty()) {
          return;
      }

      List<Order_Item__c> orderItems = [
          SELECT Product__c, Quantity__c
          FROM Order_Item__c
          WHERE Order__c IN :cancelledOrderIds
      ];

      Map<Id, Decimal> productQuantityMap = new Map<Id, Decimal>();

      for (Order_Item__c item : orderItems) {

          if (productQuantityMap.containsKey(item.Product__c)) {
              productQuantityMap.put(
                  item.Product__c,
                  productQuantityMap.get(item.Product__c) + item.Quantity__c
              );
          } else {
              productQuantityMap.put(
                  item.Product__c,
                  item.Quantity__c
              );
          }
      }

      List<Product__c> productsToUpdate = [
          SELECT Id, Stock_Quantity__c
          FROM Product__c
          WHERE Id IN :productQuantityMap.keySet()
          FOR UPDATE
      ];

      for (Product__c product : productsToUpdate) {
          product.Stock_Quantity__c =
              product.Stock_Quantity__c +
              productQuantityMap.get(product.Id);
      }

      if (!productsToUpdate.isEmpty()) {
          update productsToUpdate;
      }
  }
}
