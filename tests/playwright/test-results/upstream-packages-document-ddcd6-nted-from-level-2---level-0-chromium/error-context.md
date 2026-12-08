# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: upstream/packages/documentation/__tests__/playwright/tree.spec.ts >> tree-legacy >> should allow a tree item to be reparented from level 2 -> level 0
- Location: upstream/packages/documentation/__tests__/playwright/tree.spec.ts:124:3

# Error details

```
Test timeout of 30000ms exceeded while running "beforeEach" hook.
```

```
Error: page.waitForSelector: Test timeout of 30000ms exceeded.
Call log:
  - waiting for locator('[draggable="true"]') to be visible

```

# Page snapshot

```yaml
- generic [ref=f4e4]:
  - generic [ref=f4e5] [cursor=pointer]:
    - button "Item 1 (expanded)" [expanded] [ref=f4e6]:
      - generic [ref=f4e7]:
        - generic [ref=f4e9]: Item 1
        - code [ref=f4e10]: (expanded)
    - button [ref=f4e11]:
      - img "Actions" [ref=f4e13]
  - generic [ref=f4e14]:
    - generic [ref=f4e15] [cursor=pointer]:
      - button "Item 1.1 (expanded)" [expanded] [ref=f4e16]:
        - generic [ref=f4e17]:
          - generic [ref=f4e19]: Item 1.1
          - code [ref=f4e20]: (expanded)
      - button [ref=f4e21]:
        - img "Actions" [ref=f4e23]
    - generic [ref=f4e24]:
      - generic [ref=f4e25] [cursor=pointer]:
        - button "Item 1.1.1 (standard)" [ref=f4e26]:
          - generic [ref=f4e27]:
            - generic [ref=f4e30]: Item 1.1.1
            - code [ref=f4e31]: (standard)
        - button [ref=f4e32]:
          - img "Actions" [ref=f4e34]
      - generic [ref=f4e35] [cursor=pointer]:
        - button "Item 1.1.2 Draft (last-in-group)" [ref=f4e36]:
          - generic [ref=f4e37]:
            - generic [ref=f4e40]: Item 1.1.2
            - generic [ref=f4e41]:
              - code [ref=f4e42]: Draft
              - code [ref=f4e43]: (last-in-group)
        - button [ref=f4e44]:
          - img "Actions" [ref=f4e46]
    - generic [ref=f4e47] [cursor=pointer]:
      - button "Item 1.2 (last-in-group)" [ref=f4e48]:
        - generic [ref=f4e49]:
          - generic [ref=f4e52]: Item 1.2
          - code [ref=f4e53]: (last-in-group)
      - button [ref=f4e54]:
        - img "Actions" [ref=f4e56]
  - generic [ref=f4e57] [cursor=pointer]:
    - button "Item 2 (expanded)" [expanded] [ref=f4e58]:
      - generic [ref=f4e59]:
        - generic [ref=f4e61]: Item 2
        - code [ref=f4e62]: (expanded)
    - button [ref=f4e63]:
      - img "Actions" [ref=f4e65]
  - generic [ref=f4e66]:
    - generic [ref=f4e67] [cursor=pointer]:
      - button "Item 2.1 (expanded)" [expanded] [ref=f4e68]:
        - generic [ref=f4e69]:
          - generic [ref=f4e71]: Item 2.1
          - code [ref=f4e72]: (expanded)
      - button [ref=f4e73]:
        - img "Actions" [ref=f4e75]
    - generic [ref=f4e76]:
      - generic [ref=f4e77] [cursor=pointer]:
        - button "Item 2.1.1 (standard)" [ref=f4e78]:
          - generic [ref=f4e79]:
            - generic [ref=f4e82]: Item 2.1.1
            - code [ref=f4e83]: (standard)
        - button [ref=f4e84]:
          - img "Actions" [ref=f4e86]
      - generic [ref=f4e87] [cursor=pointer]:
        - button "Item 2.1.2 (last-in-group)" [ref=f4e88]:
          - generic [ref=f4e89]:
            - generic [ref=f4e92]: Item 2.1.2
            - code [ref=f4e93]: (last-in-group)
        - button [ref=f4e94]:
          - img "Actions" [ref=f4e96]
```

# Test source

```ts
  1   | import invariant from 'tiny-invariant';
  2   | 
  3   | import { expect, type Page, test } from '@af/integration-testing';
  4   | 
  5   | import { indentPerLevel } from '../../examples/pieces/tree-legacy/constants';
  6   | 
  7   | type TScenario = {
  8   | 	name: string;
  9   | 	beforeEach: ({ page }: { page: Page }) => Promise<void>;
  10  | };
  11  | 
  12  | const scenarios: TScenario[] = [
  13  | 	{
  14  | 		name: 'tree',
  15  | 		beforeEach: async ({ page }: { page: Page }) => {
  16  | 			await page.visitExample<typeof import('../../examples/tree.vr.ap.tsx')>(
  17  | 				'pragmatic-drag-and-drop',
  18  | 				'documentation',
  19  | 				'tree',
  20  | 			);
  21  | 			await page.waitForSelector('[draggable="true"]');
  22  | 		},
  23  | 	},
  24  | 	{
  25  | 		name: 'tree-legacy',
  26  | 		beforeEach: async ({ page }: { page: Page }) => {
  27  | 			await page.visitExample<typeof import('../../examples/tree-legacy.tsx')>(
  28  | 				'pragmatic-drag-and-drop',
  29  | 				'documentation',
  30  | 				'tree-legacy',
  31  | 			);
> 32  | 			await page.waitForSelector('[draggable="true"]');
      |               ^ Error: page.waitForSelector: Test timeout of 30000ms exceeded.
  33  | 		},
  34  | 	},
  35  | ];
  36  | 
  37  | scenarios.forEach((scenario) => {
  38  | 	test.beforeEach(async ({ page }) => {
  39  | 		await scenario.beforeEach({ page });
  40  | 	});
  41  | 
  42  | 	test.describe(`${scenario.name}`, () => {
  43  | 		test('should allow a tree item to be reordered above another item', async ({ page }) => {
  44  | 			const dragHandle = page.getByTestId('tree-item-1.2');
  45  | 			const dropTarget = page.getByTestId('tree-item-1.1');
  46  | 			await expect(dragHandle).toHaveAttribute('data-level', '1');
  47  | 			await expect(dragHandle).toHaveAttribute('data-index', '1');
  48  | 
  49  | 			const dropTargetRect = await dropTarget.boundingBox();
  50  | 			invariant(dropTargetRect, 'Could not obtain bounding box from drop target');
  51  | 
  52  | 			// drag over top quarter of drop target
  53  | 			await dragHandle.dragTo(dropTarget, {
  54  | 				targetPosition: { x: 1, y: dropTargetRect.height / 4 },
  55  | 			});
  56  | 
  57  | 			await expect(dragHandle).toHaveAttribute('data-level', '1');
  58  | 			await expect(dragHandle).toHaveAttribute('data-index', '0');
  59  | 		});
  60  | 
  61  | 		test('should allow a tree item to be reordered below another item', async ({ page }) => {
  62  | 			const dragHandle = page.getByTestId('tree-item-1.1.1');
  63  | 			const dropTarget = page.getByTestId('tree-item-1.1.2');
  64  | 			await expect(dragHandle).toHaveAttribute('data-level', '2');
  65  | 			await expect(dragHandle).toHaveAttribute('data-index', '0');
  66  | 
  67  | 			const dropTargetRect = await dropTarget.boundingBox();
  68  | 			invariant(dropTargetRect, 'Could not obtain bounding box from drop target');
  69  | 
  70  | 			// drag over bottom quarter of drop target
  71  | 			await dragHandle.dragTo(dropTarget, {
  72  | 				targetPosition: {
  73  | 					x: dropTargetRect.width - 1,
  74  | 					y: dropTargetRect.height - dropTargetRect.height / 4,
  75  | 				},
  76  | 			});
  77  | 
  78  | 			await expect(dragHandle).toHaveAttribute('data-level', '2');
  79  | 			await expect(dragHandle).toHaveAttribute('data-index', '1');
  80  | 		});
  81  | 
  82  | 		test('should allow a tree item to become a child of another tree item', async ({ page }) => {
  83  | 			const dragHandle = page.getByTestId('tree-item-1.2');
  84  | 			const dropTarget = page.getByTestId('tree-item-1.1');
  85  | 			await expect(dragHandle).toHaveAttribute('data-level', '1');
  86  | 			await expect(dragHandle).toHaveAttribute('data-index', '1');
  87  | 
  88  | 			const dropTargetRect = await dropTarget.boundingBox();
  89  | 			invariant(dropTargetRect, 'Could not obtain bounding box from drop target');
  90  | 
  91  | 			// drag over middle of drop target
  92  | 			await dragHandle.dragTo(dropTarget, {
  93  | 				targetPosition: {
  94  | 					x: dropTargetRect.width / 2,
  95  | 					y: dropTargetRect.height / 2,
  96  | 				},
  97  | 			});
  98  | 
  99  | 			await expect(dragHandle).toHaveAttribute('data-level', '2');
  100 | 			await expect(dragHandle).toHaveAttribute('data-index', '0');
  101 | 		});
  102 | 
  103 | 		test('should allow a tree item to be reparented from level 2 -> level 1', async ({ page }) => {
  104 | 			const dragHandle = page.getByTestId('tree-item-1.1.2');
  105 | 			await expect(dragHandle).toHaveAttribute('data-level', '2');
  106 | 			await expect(dragHandle).toHaveAttribute('data-index', '1');
  107 | 
  108 | 			const dragHandleRect = await dragHandle.boundingBox();
  109 | 			invariant(dragHandleRect, 'Could not obtain bounding box from drop target');
  110 | 
  111 | 			await dragHandle.hover();
  112 | 			await page.mouse.down();
  113 | 			// drag item to the bottom half and left (into the space before border-box)
  114 | 			await page.mouse.move(
  115 | 				dragHandleRect.x + indentPerLevel,
  116 | 				dragHandleRect.y + dragHandleRect.height / 2,
  117 | 			);
  118 | 			await page.mouse.up();
  119 | 
  120 | 			await expect(dragHandle).toHaveAttribute('data-level', '1');
  121 | 			await expect(dragHandle).toHaveAttribute('data-index', '1');
  122 | 		});
  123 | 
  124 | 		test('should allow a tree item to be reparented from level 2 -> level 0', async ({ page }) => {
  125 | 			const dragHandle = page.getByTestId('tree-item-1.1.2');
  126 | 			await expect(dragHandle).toHaveAttribute('data-level', '2');
  127 | 			await expect(dragHandle).toHaveAttribute('data-index', '1');
  128 | 
  129 | 			const dragHandleRect = await dragHandle.boundingBox();
  130 | 			invariant(dragHandleRect, 'Could not obtain bounding box from drop target');
  131 | 
  132 | 			await dragHandle.hover();
```