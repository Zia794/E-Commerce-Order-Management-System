
import { LightningElement, wire } from 'lwc';
import getAccounts from '@salesforce/apex/OrderController.getAccounts';
import getContacts from '@salesforce/apex/OrderController.getContacts';
import getAvailableProducts from '@salesforce/apex/ProductController.getAvailableProducts';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createOrder from '@salesforce/apex/OrderController.createOrder';
import { refreshApex } from '@salesforce/apex';

export default class OrderForm extends LightningElement {

    @wire(getAccounts)
    accounts;

    @wire(getAvailableProducts)
    availableProducts;

    selectedAccountId = '';
    selectedContactId = '';
    selectedProductId = '';
    quantity = 1;
    cartItems = [];
    isSaving = false;

    // Handle Account Selection
    handleAccountChange(event) {
        this.selectedAccountId = event.detail.value;

        // Reset selected contact when account changes
        this.selectedContactId = '';
    }

    // Handle Contact Selection
    handleContactChange(event) {
        this.selectedContactId = event.detail.value;
    }

    // Handle Product Selection
    handleProductChange(event) {
        this.selectedProductId = event.detail.value;
        this.quantity = 1;
    }

    // Handle Quantity Change
    handleQuantityChange(event) {
        this.quantity = Number(event.detail.value);
    }

    // Disable Contact Dropdown
    get isContactDisabled() {
        return !this.selectedAccountId || this.isSaving;
    }

    // Add Product to Cart
    handleAddToCart() {
        if (!this.selectedProduct || this.isAddToCartDisabled) {
            return;
        }

        const existingItem = this.cartItems.find(item => {
            return item.productId === this.selectedProductId;
        });

        if (existingItem) {
            const updatedQuantity = existingItem.quantity + this.quantity;

            if (updatedQuantity > this.selectedProduct.Stock_Quantity__c) {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Insufficient Stock',
                        message: 'You cannot add more than the available stock.',
                        variant: 'error'
                    })
                );
                return;
            }

            this.cartItems = this.cartItems.map(item => {
                if (item.productId === this.selectedProductId) {
                    return {
                        ...item,
                        quantity: updatedQuantity,
                        subtotal: updatedQuantity * item.price
                    };
                }

                return item;
            });
        } else {
            this.cartItems = [
                ...this.cartItems,
                {
                    productId: this.selectedProduct.Id,
                    name: this.selectedProduct.Name,
                    code: this.selectedProduct.Product_Code__c,
                    price: this.selectedProduct.Price__c,
                    quantity: this.quantity,
                    subtotal: this.selectedProduct.Price__c * this.quantity
                }
            ];
        }

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Product Added',
                message: `${this.selectedProduct.Name} added to cart.`,
                variant: 'success'
            })
        );

        this.quantity = 1;
    }

    // Check Cart Items
    get hasCartItems() {
        return this.cartItems.length > 0;
    }

    // Calculate Cart Total
    get cartTotal() {
        return this.cartItems.reduce((total, item) => {
            return total + item.subtotal;
        }, 0);
    }

    // Remove Product from Cart
    handleRemoveFromCart(event) {
        const productId = event.currentTarget.dataset.productId;

        this.cartItems = this.cartItems.filter(item => {
            return item.productId !== productId;
        });
    }

    // Account Dropdown Options
    get accountOptions() {
        if (this.accounts.data) {
            return this.accounts.data.map(account => {
                return {
                    label: account.Name,
                    value: account.Id
                };
            });
        }

        return [];
    }

    // Contact Dropdown Options
    get contactOptions() {
        if (this.contacts.data) {
            return this.contacts.data.map(contact => {
                return {
                    label: contact.Name,
                    value: contact.Id
                };
            });
        }

        return [];
    }

    // Product Dropdown Options
    get productOptions() {
        if (this.availableProducts.data) {
            return this.availableProducts.data.map(product => {
                return {
                    label: product.Name,
                    value: product.Id
                };
            });
        }

        return [];
    }

    // Get Selected Product Details
    get selectedProduct() {
        if (this.availableProducts.data && this.selectedProductId) {
            return this.availableProducts.data.find(product => {
                return product.Id === this.selectedProductId;
            });
        }

        return null;
    }

    // Disable Add to Cart Button
    get isAddToCartDisabled() {
        return (
            this.isSaving ||
            !this.selectedProduct ||
            this.quantity < 1 ||
            this.quantity > this.selectedProduct.Stock_Quantity__c
        );
    }

    // Disable Create Order Button
    get isCreateOrderDisabled() {
        return (
            this.isSaving ||
            !this.selectedAccountId ||
            this.cartItems.length === 0
        );
    }

    // Create Order
    async handleCreateOrder() {
        if (this.isCreateOrderDisabled) {
            return;
        }

        this.isSaving = true;

        const cartItemsToSend = this.cartItems.map(item => {
            return {
                productId: item.productId,
                quantity: item.quantity
            };
        });

        try {
            const orderId = await createOrder({
                accountId: this.selectedAccountId,
                contactId: this.selectedContactId || null,
                cartItems: cartItemsToSend
            });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Order Created',
                    message: 'Your order has been saved successfully. Order ID: ' + orderId,
                    variant: 'success'
                })
            );

            // Clear cart and selections after successful save
            this.cartItems = [];
            this.selectedAccountId = '';
            this.selectedContactId = '';
            this.selectedProductId = '';
            this.quantity = 1;

            // Refresh product stock from Salesforce
            await refreshApex(this.availableProducts);

        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Order Failed',
                    message: error.body?.message || 'Something went wrong while creating the order.',
                    variant: 'error'
                })
            );
        } finally {
            this.isSaving = false;
        }
    }

    // Get Contacts Based on Selected Account
    @wire(getContacts, { accountId: '$selectedAccountId' })
    contacts;

}
