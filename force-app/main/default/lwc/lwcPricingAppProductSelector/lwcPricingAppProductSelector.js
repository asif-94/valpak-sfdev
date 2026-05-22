import { LightningElement, api, track, wire } from 'lwc';
//import getProductsOld from '@salesforce/apex/PricingAppProductService.getProducts';
import getProducts from '@salesforce/apex/PricingAppController.getStandardRateCards';
import { getLogger } from 'c/logger';


export default class LwcPricingAppProductSelector extends LightningElement {
  @track searchTerm = '';
  @track selectedCategory = 'All';
  @track selectedProduct = null;
  @track quantity = 1;
  products = [];
  categories = [];
  @api isloading = false;
  @api sessionId;
  @api logger = getLogger();

  // @wire taps Lightning Data Service so cacheable=true serves repeat loads instantly.
  @wire(getProducts)
  wiredProducts({ error, data }) {
    if (data) {
      this.products = data;
      this.computeCategories();
    } else if (error) {
      console.error('Failed to load products', error);
      this.products = [];
      this.computeCategories();
    } 
  }

computeCategories() {
    const rawCategories = (this.products || [])
        .map(p => p.pricingAppCategory)
        .filter(Boolean);

    // Unique categories
    let uniqueCategories = [...new Set(rawCategories)];

    // Remove "Other"
    uniqueCategories = uniqueCategories.filter(cat => cat !== 'Other');

    // Build final order
    const finalCategories = ['All', ...uniqueCategories];

    // Add "Other" at the end if it exists
    if (rawCategories.includes('Other')) {
        finalCategories.push('Other');
    }

    this.categories = finalCategories.map(cat => ({
        name: cat,
        variant: cat === this.selectedCategory ? 'brand' : 'neutral'
    }));
}
  get filteredProducts() {
    const term = (this.searchTerm || '').toLowerCase();
    return (this.products || []).filter((product) => {
      const matchesSearch =
        product.productName.toLowerCase().includes(term) ||
        product.productCode.toLowerCase().includes(term) ||
        (product.pricingAppCategory && product.pricingAppCategory.toLowerCase().includes(term));
      const matchesCategory = this.selectedCategory === 'All' || product.pricingAppCategory === this.selectedCategory;
      return matchesSearch && matchesCategory;
    });
  }

  get noMatches() {
    return this.filteredProducts.length === 0;
  }

  handleSearch(evt) {
    this.searchTerm = evt.target.value;
  }

 handleCategorySelect(e) {
        this.selectedCategory = e.currentTarget.dataset.value;

        // re-compute decorated categories
        this.computeCategories();
    }

  selectProduct(evt) {
    const id = evt.currentTarget.dataset.key;
    this.selectedProduct = this.products.find((p) => p.key === id) || null;
  }

  handleQtyChange(evt) {
    this.quantity = Math.max(1, parseInt(evt.target.value) || 1);
  }

  // Simple client-side price calculation matches LwcPricingApp.calculatePrice
  calculatePrice(basePrice, qty) {
    if (qty >= 100) return +(basePrice * 0.8).toFixed(2);
    if (qty >= 10) return +(basePrice * 0.95).toFixed(2);
    return +basePrice.toFixed(2);
  }

  get unitPrice() {
    return this.selectedProduct ? this.calculatePrice(this.selectedProduct.rate, this.quantity) : 0;
  }

  get totalPrice() {
    return +(this.unitPrice * this.quantity).toFixed(2);
  }



  addToEstimate() {
    if (!this.selectedProduct || this.quantity < 1) return;

    this.dispatchEvent(
      new CustomEvent('addproduct', {
        detail: { product: this.selectedProduct, quantity: this.quantity },
      })
    );

    this.selectedProduct = null;
    this.quantity = 1;
  }
  quickAdd(event) {
    event.stopPropagation();

    if (this.isloading) return; // While loading, ignore clicks

    const productId = event.currentTarget?.dataset?.id;
    if (!productId || !this.products?.length) return;

    // snapshot the array to avoid mutation during execution
    const products = [...this.products];

    const product = products.find(p => String(p.key) === String(productId));

    if (!product) {
      console.warn('Product not found for id', productId);
      return;
    }

    const quantity = Number(product.initialQty ?? 1);
    //console.log('Product...'+JSON.stringify(product));

     this.logger.setScenario('Pricing Estimator Add Product');
     this.logger
        .info('Quick add product - ' + 'Product Code = '+product.productCode+ ' Product Name = ' + product.productName)
        .addTag('Pricing Estimator')
        .addTag('LWC-SessionId: ' + this.sessionId)
    this.logger.saveLog();

    this.dispatchEvent(new CustomEvent('addproduct', {
      detail: {
        product: { ...product },
        quantity
      },
      bubbles: true,
      composed: true
    }));
  }




}