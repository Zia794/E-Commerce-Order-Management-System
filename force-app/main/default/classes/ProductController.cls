public with sharing class ProductController {
    //1st method
    @AuraEnabled(cacheable = true)
    public static List<Product__c> getActiveProducts(){
        List<Product__c> products = [
            SELECT Id, Name, Product_Code__c, Category__c, Price__c, Stock_Quantity__c
            FROM Product__c
            WHERE Is_Active__c = TRUE 
        ];
        return products;
    }
    //2nd method
    @AuraEnabled(cacheable = true)
    public static List<Product__c> getAvailableProducts(){
        List<Product__c> avProducts = [
            SELECT Id, Name, Product_Code__c, Category__c, Price__c, Stock_Quantity__c
            FROM Product__c
            WHERE Is_Active__c = TRUE AND Stock_Quantity__c > 0 
        ];
        return avProducts;
    }

}