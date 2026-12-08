
import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

import getRefundablePayments from '@salesforce/apex/RefundController.getRefundablePayments';
import createRefund from '@salesforce/apex/RefundController.createRefund';

export default class RefundManagement extends LightningElement {

    payments = [];
    selectedPaymentId = '';

    refundAmount = '';
    refundDate = '';
    refundReason = '';
    refundReference = '';

    isLoading = false;

    // Store complete wire result for refreshApex
    wiredPaymentsResult;

    // Load refundable payments
    @wire(getRefundablePayments)
    wiredPayments(result) {

        this.wiredPaymentsResult = result;

        const { data, error } = result;

        if (data) {
            this.payments = data;
        } else if (error) {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );
        }
    }

    // Payment dropdown options
    get paymentOptions() {
        return this.payments.map(payment => ({
            label: `${payment.paymentNumber} - Amount: ${payment.paymentAmount} - Remaining: ${payment.remainingAmount}`,
            value: payment.paymentId
        }));
    }

    // Selected payment details
    get selectedPayment() {
        return this.payments.find(
            payment => payment.paymentId === this.selectedPaymentId
        );
    }

    // Disable buttons while loading or no payment selected
    get isSubmitDisabled() {
        return !this.selectedPaymentId || this.isLoading;
    }

    // Payment selection
    handlePaymentChange(event) {
        this.selectedPaymentId = event.detail.value;
        this.refundAmount = '';
    }

    // Refund amount
    handleRefundAmountChange(event) {
        this.refundAmount = event.detail.value;
    }

    // Refund date
    handleRefundDateChange(event) {
        this.refundDate = event.detail.value;
    }

    // Refund reason
    handleRefundReasonChange(event) {
        this.refundReason = event.detail.value;
    }

    // Refund reference
    handleRefundReferenceChange(event) {
        this.refundReference = event.detail.value;
    }

    // Fill remaining amount for full refund
    handleFullRefund() {
        if (this.selectedPayment) {
            this.refundAmount = this.selectedPayment.remainingAmount;
        }
    }

    // Create refund record
    async handleCreateRefund() {

        if (!this.selectedPaymentId) {
            this.showToast(
                'Warning',
                'Please select a Payment.',
                'warning'
            );
            return;
        }

        const amount = Number(this.refundAmount);
        const remaining = Number(
            this.selectedPayment.remainingAmount
        );

        if (!Number.isFinite(amount) || amount <= 0) {
            this.showToast(
                'Warning',
                'Please enter a valid Refund Amount.',
                'warning'
            );
            return;
        }

        if (amount > remaining) {
            this.showToast(
                'Warning',
                'Refund Amount cannot exceed the remaining refundable amount.',
                'warning'
            );
            return;
        }

        this.isLoading = true;

        const loadingStartedAt = Date.now();

        try {
            await createRefund({
                paymentId: this.selectedPaymentId,
                refundAmount: amount,
                refundDate: this.refundDate || null,
                refundReason: this.refundReason,
                refundReference: this.refundReference
            });

            this.showToast(
                'Success',
                'Refund record created successfully.',
                'success'
            );

            // Reset form fields
            this.refundAmount = '';
            this.refundDate = '';
            this.refundReason = '';
            this.refundReference = '';

            // Refresh payment data without page reload
            await this.refreshPayments();

        } catch (error) {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );
        } finally {

            // Keep spinner visible for at least 700ms
            const elapsed = Date.now() - loadingStartedAt;
            const remainingTime = Math.max(0, 700 - elapsed);

            if (remainingTime > 0) {
                await new Promise(resolve =>
                    setTimeout(resolve, remainingTime)
                );
            }

            this.isLoading = false;
        }
    }

    // Refresh refundable payments
    async refreshPayments() {

        if (this.wiredPaymentsResult) {
            await refreshApex(this.wiredPaymentsResult);
        }

        // Clear selection if payment is no longer refundable
        if (!this.payments.some(
            payment => payment.paymentId === this.selectedPaymentId
        )) {
            this.selectedPaymentId = '';
        }
    }

    // Show toast message
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
        variant
            })
        );
    }

    // Extract Apex error message
    getErrorMessage(error) {
        return error?.body?.message
            || 'An unexpected error occurred.';
    }
}
