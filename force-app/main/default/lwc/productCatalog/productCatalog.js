
import { LightningElement, wire } from 'lwc';
import getActiveProducts from '@salesforce/apex/ProductController.getActiveProducts';

export default class ProductCatalog extends LightningElement {
    @wire(getActiveProducts)
    activeProducts;

    searchKey = '';

    categoryOptions = [
        { label: 'All Categories', value: 'All' },
        { label: 'Electronics', value: 'Electronics' },
        { label: 'Accessories', value: 'Accessories' },
        { label: 'Clothing', value: 'Clothing' },
        { label: 'Home Appliances', value: 'Home Appliances' }
    ];

    sortOptions = [
        { label: 'Default', value: 'Default' },
        { label: 'Price: Low to High', value: 'PriceLowHigh' },
        { label: 'Price: High to Low', value: 'PriceHighLow' },
        { label: 'Name: A to Z', value: 'NameAZ' }
    ];

    selectedSort = 'Default';
    selectedCategory = 'All';

    handleSearch(event) {
        this.searchKey = event.target.value;
    }

    handleCategoryChange(event) {
        this.selectedCategory = event.detail.value;
    }

    handleSortChange(event) {
        this.selectedSort = event.detail.value;
    }

    get filteredProducts() {
        if (!this.activeProducts.data) {
            return [];
        }

        const searchKey = this.searchKey.toLowerCase();

        let filteredList = this.productsWithStockStatus.filter(product => {
            const matchesSearch =
                product.Name.toLowerCase().includes(searchKey) ||
                product.Product_Code__c.toLowerCase().includes(searchKey);

            const matchesCategory =
                this.selectedCategory === 'All' ||
                product.Category__c === this.selectedCategory;

            return matchesSearch && matchesCategory;
        });

        if (this.selectedSort === 'PriceLowHigh') {
            filteredList.sort((a, b) => a.Price__c - b.Price__c);

        } else if (this.selectedSort === 'PriceHighLow') {
            filteredList.sort((a, b) => b.Price__c - a.Price__c);

        } else if (this.selectedSort === 'NameAZ') {
            filteredList.sort((a, b) => a.Name.localeCompare(b.Name));
        }

        return filteredList;
    }

    // Check the stock quantity
    get productsWithStockStatus() {
        if (!this.activeProducts.data) {
            return [];
        }

        return this.activeProducts.data.map(product => {
            let stockStatus;
            let stockStatusClass;

            if (product.Stock_Quantity__c === 0) {
                stockStatus = 'Out of Stock';
                stockStatusClass = 'slds-text-color_error';

            } else if (
                product.Stock_Quantity__c > 0 &&
                product.Stock_Quantity__c <= 5
            ) {
                stockStatus = 'Low Stock';
                stockStatusClass = 'slds-text-color_error';

            } else {
                stockStatus = 'In Stock';
                stockStatusClass = 'slds-text-color_success';
            }

            return {
                ...product,
                stockStatus: stockStatus,
                stockStatusClass: stockStatusClass
            };
        });
    }
}
