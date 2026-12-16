// This test verifies that an error is emitted when a value of interface
// type is default-initialized. Interface-typed values are existential:
// the concrete type that implements the interface is not known at compile
// time, so no default value can be synthesized for them.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl -entry computeMain -stage compute

//Disabled due to issue 9462
//DISABLE_TEST:SIMPLE(filecheck=CHECK): -target spirv -entry computeMain -stage compute


interface IHelper
{
    int getVal();
}

struct HelperImpl1 : IHelper
{
    int storedVal;

    int getVal() { return storedVal; }
}

struct HelperImpl2 : IHelper
{
    int storedVal;

    int getVal() { return storedVal + 1; }
}

struct HelperImpl3 : IHelper
{
    int storedVal;

    int getVal() { return storedVal + 2; }
}

// A field of interface type cannot be default-initialized.
struct FieldInit
{
    IHelper field = {};
//CHECK:            ^ cannot default-initialize 'IHelper': a value of interface type 'IHelper' has no default
//CHECK:            ^ the concrete type that implements 'IHelper' is not known at compile time, so no default value exists; provide an explicit initializer or leave the variable uninitialized
}

// An aggregate type with a member of interface type cannot be
// default-initialized either, because doing so would require a default
// value for the member.
struct Aggregate
{
    IHelper member;
}

static Aggregate gAggregate = {};
//CHECK:                      ^ cannot default-initialize 'Aggregate': a value of interface type 'IHelper' has no default
//CHECK:                      ^ the concrete type that implements 'IHelper' is not known at compile time, so no default value exists; provide an explicit initializer or leave the variable uninitialized

// Neither can an array of interface-typed values.
static IHelper gArray[2] = {};
//CHECK:                   ^ cannot default-initialize 'IHelper[2]': a value of interface type 'IHelper' has no default
//CHECK:                   ^ the concrete type that implements 'IHelper' is not known at compile time, so no default value exists; provide an explicit initializer or leave the variable uninitialized

IHelper test(int val)
{
    // Declaring an interface-typed variable without an initializer is fine...
    IHelper ret;

    // ...but default-initializing it is not.
    IHelper ret0 = {};
//CHECK:           ^ cannot default-initialize 'IHelper': a value of interface type 'IHelper' has no default
//CHECK:           ^ the concrete type that implements 'IHelper' is not known at compile time, so no default value exists; provide an explicit initializer or leave the variable uninitialized

    switch (val % 4)
    {
    case 0:
    {
        // Initializing from a concrete value is fine.
        IHelper ret2 = { HelperImpl1(val) };
        ret = ret2;
        break;
    }

    case 1:
    {
        IHelper ret2 = { HelperImpl2(val) };
        ret = ret2;
        break;
    }

    case 2:
    {
        IHelper ret2 = { HelperImpl3(val) };
        ret = ret2;
        break;
    }

    default:
        ret = HelperImpl3(val);
        break;
    }

    return ret;
}

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=gOutputBuffer
RWStructuredBuffer<int> gOutputBuffer;

[numthreads(4, 1, 1)]
void computeMain(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    uint tid = dispatchThreadID.x;
    IHelper helper = test(int(tid));
    int outputVal = helper.getVal();
    gOutputBuffer[tid] = outputVal;
}
